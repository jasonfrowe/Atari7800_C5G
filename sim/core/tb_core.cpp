// The core (rtl/console/core_wrap.sv) running a cartridge image from a .a78 file.
// Every frame prints a CRC of its pixels and of the audio; tb_console runs
// the whole console (menu, SD card, SRAM) and prints the same from the
// game's start, so the two can be compared frame by frame.
//
//   ./obj_dir/Vcore_sim GAME.a78 FRAMES [OUTDIR]
//
// ROM and cart RAM answer one clk_sys after the address (as block RAM).
// Each frame is captured from ce_pix, HBlank and VBlank; the last frame is
// written to OUTDIR/last.ppm (and every 30th frame to OUTDIR/fNNN.ppm). The
// bench reports the picture's size and checks, for every visible pixel,
// that RED/GREEN/BLUE equal the NWARM palette entry of pix_index (the
// output the C5G frame buffer will store).
//
// Header fields are read as the MiSTer wrapper reads them (Atari7800.sv):
// bytes 49-52 ROM size, 53-54 flags, 58 save device, 59-61 "ACM", 63 XM,
// 64 mapper (v4 headers only).
#include "Vcore_wrap.h"
typedef Vcore_wrap Top;
#include "verilated.h"
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <cstring>
#include <string>
#include <vector>
#include <map>
#include <algorithm>

static uint32_t nwarm[256];

static bool load_palette(const char *path) {
    FILE *f = fopen(path, "r");
    if (!f) return false;
    for (int i = 0; i < 256; i++) if (fscanf(f, "%x", &nwarm[i]) != 1) { fclose(f); return false; }
    fclose(f);
    return true;
}

struct Frame { std::vector<std::vector<uint32_t>> lines; };

static void write_ppm(const std::string &path, const Frame &fr) {
    size_t w = 0;
    for (auto &l : fr.lines) if (l.size() > w) w = l.size();
    FILE *f = fopen(path.c_str(), "wb");
    if (!f) return;
    fprintf(f, "P6\n%zu %zu\n255\n", w, fr.lines.size());
    for (auto &l : fr.lines)
        for (size_t x = 0; x < w; x++) {
            uint32_t c = x < l.size() ? l[x] : 0;
            uint8_t px[3] = {(uint8_t)(c >> 16), (uint8_t)(c >> 8), (uint8_t)c};
            fwrite(px, 1, 3, f);
        }
    fclose(f);
}

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: %s GAME.a78 FRAMES [OUTDIR]\n", argv[0]); return 2; }
    Verilated::commandArgs(argc, argv);
    const char *outdir = argc > 3 ? argv[3] : ".";
    int frames = atoi(argv[2]);

    FILE *f = fopen(argv[1], "rb");
    if (!f) { perror(argv[1]); return 2; }
    std::vector<uint8_t> file;
    int c;
    while ((c = fgetc(f)) != EOF) file.push_back((uint8_t)c);
    fclose(f);
    bool is78 = file.size() >= 128 && memcmp(&file[1], "ATARI7800", 9) == 0;
    if (!is78) {                       // a 2600 image: no header
        file.insert(file.begin(), 128, 0);
    }
    std::vector<uint8_t> rom(file.begin() + 128, file.end());
    uint32_t hsize = (uint32_t)file[49] << 24 | file[50] << 16 | file[51] << 8 | file[52];
    uint32_t size = hsize && hsize < rom.size() ? hsize : (uint32_t)rom.size();
    if (!load_palette("rtl/palettes/NWARM.hex")) { fprintf(stderr, "no rtl/palettes/NWARM.hex (run from sim/core)\n"); return 2; }

    Top *d = new Top;
    d->cart_flags = file[53] << 8 | file[54];
    d->cart_save = file[58];
    d->math_en = memcmp(&file[59], "ACM", 3) == 0;
    d->cart_xm = file[63];
    d->cart_mapper = file[0] >= 4 ? file[64] : 0;
    d->cart_size = size;
    d->tia_mode = !is78;               // 2600: bank switching left at the default (4K, F8, ...)
    if (!is78) printf("%s: 2600 image, %u bytes\n", argv[1], size);
    else printf("%s: header v%d, ROM %u bytes, flags %04X, save %d, math %d, xm %02X, mapper %d\n",
           argv[1], file[0], size, d->cart_flags, d->cart_save, d->math_en, d->cart_xm, d->cart_mapper);

    std::vector<uint8_t> cartram(1 << 18, 0);
    long vid = 0;
    // One clk_vid period; clk_sys rises with every 4th clk_vid rise.
    auto step = [&]() {
        bool sys_rise = (vid % 4) == 0;
        d->clk_vid = 1; if (sys_rise) d->clk_sys = 1;
        d->eval();
        if (sys_rise) {
            // block-RAM-like answers: registered on this clk_sys edge
            uint32_t a = d->cart_addr;
            d->cart_data = a < rom.size() ? rom[a] : 0xFF;
            uint32_t ra = d->cartram_addr;
            if (d->cartram_wr) cartram[ra] = d->cartram_wrdata;
            d->cartram_data = cartram[ra];
        }
        d->clk_vid = 0; if ((vid % 4) == 2) d->clk_sys = 0;
        d->eval();
        vid++;
    };

    d->reset = 1;
    for (int i = 0; i < 4000; i++) step();
    d->reset = 0;

    Frame cur;
    std::vector<uint32_t> line;
    int done = 0, mismatches = 0, pvs = 0, phb = 1;
    long pixels = 0;
    uint32_t vcrc = 0, acrc = 0;
    auto mix = [](uint32_t c, uint32_t v) { return (c ^ v) * 16777619u + 0x9E3779B9u; };
    std::map<size_t, int> widths;
    // PRESS=bits:first:last -- hold joystick A bits (hex; 10 = button 1,
    // 20 = button 2) from frame first to frame last
    unsigned press_bits = 0; int press_a = -1, press_b = -1;
    if (getenv("PRESS")) sscanf(getenv("PRESS"), "%x:%d:%d", &press_bits, &press_a, &press_b);
    while (done < frames) {
        d->joya = (done >= press_a && done <= press_b) ? press_bits : 0;
        // GAMERESET=first:last -- hold the console's Reset switch
        if (getenv("GAMERESET")) {
            int r0 = 0, r1 = -1;
            sscanf(getenv("GAMERESET"), "%d:%d", &r0, &r1);
            d->sw_reset = done >= r0 && done <= r1;
        }
        step();
        if ((vid % 4) != 1) continue;              // just after a clk_sys rise
        if (d->ce_pix && !d->hblank && !d->vblank) {
            uint32_t rgb = d->red << 16 | d->green << 8 | d->blue;
            line.push_back(rgb);
            pixels++;
            vcrc = mix(vcrc, rgb);
            if (rgb != nwarm[d->pix_index] && mismatches++ < 5)
                printf("index mismatch: frame %d line %zu x %zu: rgb %06X, NWARM[%02X] = %06X\n",
                       done, cur.lines.size(), line.size() - 1, rgb, d->pix_index, nwarm[d->pix_index]);
        }
        acrc = mix(acrc, (uint32_t)d->audio_l << 16 | d->audio_r);
        // WAV=path: every 300th step's samples, raw signed 16-bit L/R pairs
        {
            static FILE *wav = getenv("WAV") ? fopen(getenv("WAV"), "wb") : nullptr;
            static long wn = 0;
            if (wav && ++wn % 300 == 0) {
                int16_t lr[2] = {(int16_t)(d->audio_l ^ 0x8000), (int16_t)(d->audio_r ^ 0x8000)};
                fwrite(lr, 2, 2, wav);
            }
        }
        if (d->hblank && !phb && !line.empty()) { cur.lines.push_back(line); widths[line.size()]++; line.clear(); }
        phb = d->hblank;
        if (d->vsync && !pvs) {
            if (!cur.lines.empty()) {
                done++;
                printf("frame %d video %08X audio %08X\n", done, vcrc, acrc);
                if (done % 30 == 0) { char n[64]; snprintf(n, sizeof n, "%s/f%03d.ppm", outdir, done); write_ppm(n, cur); }
                if (getenv("DUMP")) {
                    int a0 = 0, a1 = -1;
                    sscanf(getenv("DUMP"), "%d:%d", &a0, &a1);
                    if (done >= a0 && done <= a1) { char n[64]; snprintf(n, sizeof n, "%s/g%03d.ppm", outdir, done); write_ppm(n, cur); }
                }
                if (done == frames) {
                    write_ppm(std::string(outdir) + "/last.ppm", cur);
                    std::map<uint32_t, int> hist;
                    for (auto &l : cur.lines) for (auto px : l) hist[px]++;
                    std::vector<std::pair<int, uint32_t>> h;
                    for (auto &kv : hist) h.push_back({kv.second, kv.first});
                    std::sort(h.rbegin(), h.rend());
                    printf("last frame: %zu lines; colours by share:", cur.lines.size());
                    long tot = 0; for (auto &x : h) tot += x.first;
                    for (size_t i = 0; i < h.size() && i < 4; i++) printf(" %06X %.1f%%", h[i].second, 100.0 * h[i].first / tot);
                    printf("\n");
                }
            }
            cur.lines.clear();
            vcrc = 0; acrc = 0;
        }
        pvs = d->vsync;
    }
    printf("line widths seen:");
    for (auto &kv : widths) printf(" %zu x%d", kv.first, kv.second);
    printf("\n%d frames, %ld pixels, %d index mismatches, %.1f s of console time\n",
           frames, pixels, mismatches, vid / 57.272727e6);
    delete d;
    return mismatches ? 1 : 0;
}
