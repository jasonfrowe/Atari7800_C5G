// The whole console (rtl/console/console.sv): it boots into the menu, which
// reads a FAT32 card image through the SD card model, the bench presses
// fire on the first entry, the menu loads the game into the SRAM (modelled
// at its pins) and launches it.
//
//   ./obj_console/Vconsole CARD.img GAME_FRAMES OUTDIR [GAME.a78]
//
// With GAME.a78 (the file on the card), at the launch: the SRAM must hold
// the file's ROM bytes from address 0, and the cart settings the console
// took from the header must be those the MiSTer wrapper would take (size,
// flags, save, "ACM", XM, v4 mapper). Pass/fail is these checks and the
// SRAM write checks; the frame CRCs are for comparing with tb_core (the
// game starts with the RIOT/TIA state the menu left, as after a console
// Reset, so its timing may differ from a power-on by a few lines).
//
// Menu frames go to OUTDIR/menuNNN.ppm (every 30th). From the game's start
// (menu_mode falls) each frame prints "frame N video V audio A", the same
// as tb_core prints for the core with ideal memory, so the two can be
// compared frame by frame (Makefile: make flow ROM=...).
//
// SRAM model: data valid one clk_vid after the address settles, garbage
// before; a write must hold its address and data while WE is low.
#include "Vconsole.h"
#include "verilated.h"
#include "sd_model.h"
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <string>
#include <vector>

static SDCard sd;

static void write_ppm(const std::string &path, const std::vector<std::vector<uint32_t>> &lines) {
    size_t w = 0;
    for (auto &l : lines) if (l.size() > w) w = l.size();
    FILE *f = fopen(path.c_str(), "wb");
    if (!f) return;
    fprintf(f, "P6\n%zu %zu\n255\n", w, lines.size());
    for (auto &l : lines)
        for (size_t x = 0; x < w; x++) {
            uint32_t c = x < l.size() ? l[x] : 0;
            uint8_t px[3] = {(uint8_t)(c >> 16), (uint8_t)(c >> 8), (uint8_t)c};
            fwrite(px, 1, 3, f);
        }
    fclose(f);
}

int main(int argc, char **argv) {
    if (argc < 4) { fprintf(stderr, "usage: %s CARD.img GAME_FRAMES OUTDIR\n", argv[0]); return 2; }
    Verilated::commandArgs(argc, argv);
    sd.img = fopen(argv[1], "r+b");
    if (!sd.img) { perror(argv[1]); return 2; }
    int game_frames = atoi(argv[2]);
    std::string outdir = argv[3];
    std::vector<uint8_t> file;
    if (argc > 4) {
        FILE *g = fopen(argv[4], "rb");
        if (!g) { perror(argv[4]); return 2; }
        int c;
        while ((c = fgetc(g)) != EOF) file.push_back((uint8_t)c);
        fclose(g);
    }
    int fails = 0;

    Vconsole *d = new Vconsole;
    std::vector<uint16_t> sram(1 << 18, 0xA5A5);
    uint32_t last_a = 0xFFFFFFFF, we_a = 0;
    uint16_t we_d = 0;
    bool pwe = true;
    int sram_errors = 0;
    long vid = 0;

    auto step = [&]() {
        bool sys_rise = (vid % 4) == 0;
        d->clk_vid = 1; if (sys_rise) d->clk_sys = 1;
        d->eval();
        {
            uint32_t a = d->SRAM_A;
            bool we = d->SRAM_WE_n;
            if (pwe && !we) { we_a = a; we_d = d->SRAM_D_out; }
            if (!pwe && we) {
                if ((a != we_a || d->SRAM_D_out != we_d || !d->SRAM_D_oe) && sram_errors++ < 5)
                    printf("SRAM write unstable at %ld\n", vid);
                uint16_t &m = sram[a];
                if (!d->SRAM_LB_n) m = (m & 0xFF00) | (we_d & 0x00FF);
                if (!d->SRAM_UB_n) m = (m & 0x00FF) | (we_d & 0xFF00);
            }
            pwe = we;
            bool reading = !d->SRAM_CE_n && !d->SRAM_OE_n && we;
            d->SRAM_D_in = (reading && !d->SRAM_D_oe && a == last_a) ? sram[a] : 0x5A5A;
            last_a = a;
        }
        if (sys_rise) {
            sd.tick(d->sd_cs, d->sd_sck, d->sd_mosi);
            d->sd_miso = sd.miso;
        }
        d->clk_vid = 0; if ((vid % 4) == 2) d->clk_sys = 0;
        d->eval();
        vid++;
    };

    d->reset = 1; d->reset_pwr = 1;
    for (int i = 0; i < 4000; i++) step();
    d->reset = 0; d->reset_pwr = 0;

    std::vector<std::vector<uint32_t>> cur;
    std::vector<uint32_t> line;
    int phb = 1, pvs = 0, menu_frames = 0, game = -1;
    uint32_t vcrc = 0, acrc = 0;
    auto mix = [](uint32_t c, uint32_t v) { return (c ^ v) * 16777619u + 0x9E3779B9u; };
    bool was_menu = true;
    long launch_vid = -1;
    while (game < game_frames) {
        step();
        if ((vid % 4) != 1) continue;
        // menu: fire for 4 frames every 90 frames, from frame 120, until it launches
        // HOLDFIRE=1: hold fire from the first press until 1 s after the
        // launch; the game's first frame must come after the release
        bool holdfire = getenv("HOLDFIRE") != nullptr;
        if (d->menu_mode) {
            bool fire = menu_frames >= 120 && (holdfire || (menu_frames % 90) < 4);
            // MENUDOWN=1: down once first (past /ASTROCART/, sorted first)
            bool down = getenv("MENUDOWN") && menu_frames >= 100 && menu_frames < 104;
            d->joya = fire ? 0x10 : down ? 0x04 : 0x00;
            if (menu_frames > 3000) { printf("FAIL: no launch after %d menu frames\n", menu_frames); return 1; }
        } else {
            d->joya = (holdfire && (launch_vid < 0 || vid < launch_vid + (long)57272727)) ? 0x10 : 0;
            // GAMEFIRE=1: fire for 4 frames in every 60 of the game (high score entry)
            if (getenv("GAMEFIRE") && game >= 0 && game % 60 >= 30 && game % 60 < 34) d->joya = 0x10;
            static bool reported = false;
            if (holdfire && !reported && !d->core_held && launch_vid >= 0) {
                double t = (vid - launch_vid) / 57.272727e6;
                printf("core released %.2f s after the launch (fire released at 1.00 s)\n", t);
                if (t < 1.0) { printf("FAIL: the game started with fire still down\n"); fails++; }
                reported = true;
            }
            if (was_menu) {
                printf("launch after %d menu frames (%.2f s); %ld SD block reads\n", menu_frames, vid / 57.272727e6, sd.reads);
                bool is78 = file.size() > 128 && memcmp(&file[1], "ATARI7800", 9) == 0;
                if (!file.empty() && !is78) {
                    // a 2600 image: the whole file at SRAM 0, 2600 mode, size = file size
                    int bad = 0;
                    for (uint32_t i = 0; i < file.size(); i++) {
                        uint8_t got = (i & 1) ? sram[i >> 1] >> 8 : sram[i >> 1] & 0xFF;
                        if (got != file[i] && bad++ < 5) printf("FAIL: SRAM %05X = %02X, file %02X\n", i, got, file[i]);
                    }
                    bool cfg_ok = d->g_tia && d->g_size == file.size() && d->g_flags == 0 && !d->g_math;
                    printf("%s: 2600 image, %zu bytes in the SRAM (%d wrong); tia %d size %u\n",
                           (bad || !cfg_ok) ? "FAIL" : "ok", file.size(), bad, d->g_tia, d->g_size);
                    if (bad || !cfg_ok) fails++;
                }
                if (!file.empty() && is78) {
                    const uint8_t *h = file.data();
                    uint32_t romlen = file.size() - 128;
                    uint32_t hs = (uint32_t)h[49] << 24 | h[50] << 16 | h[51] << 8 | h[52];
                    uint32_t want_size = hs && hs < romlen ? hs : romlen;
                    int bad = 0;
                    for (uint32_t i = 0; i < romlen; i++) {
                        uint8_t got = (i & 1) ? sram[i >> 1] >> 8 : sram[i >> 1] & 0xFF;
                        if (got != file[128 + i] && bad++ < 5) printf("FAIL: SRAM %05X = %02X, file %02X\n", i, got, file[128 + i]);
                    }
                    if (bad) fails++;
                    uint32_t wf = h[53] << 8 | h[54];
                    bool wm = h[59] == 'A' && h[60] == 'C' && h[61] == 'M';
                    uint32_t wmap = h[0] >= 4 ? h[64] : 0;
                    bool cfg_ok = !d->g_tia && d->g_size == want_size && d->g_flags == wf && d->g_save == h[58] &&
                                  d->g_math == wm && d->g_xm == h[63] && d->g_mapper == wmap;
                    printf("%s: ROM %u bytes in the SRAM (%d wrong); settings size %u flags %04X save %d math %d xm %02X mapper %d\n",
                           (bad || !cfg_ok) ? "FAIL" : "ok", romlen, bad, d->g_size, d->g_flags, d->g_save, d->g_math, d->g_xm, d->g_mapper);
                    if (!cfg_ok) { printf("FAIL: expected size %u flags %04X save %d math %d xm %02X mapper %d\n",
                                          want_size, wf, h[58], wm, h[63], wmap); fails++; }
                }
                game = 0; vcrc = 0; acrc = 0; cur.clear(); line.clear();
            }
        }
        if (was_menu && !d->menu_mode) launch_vid = vid;
        was_menu = d->menu_mode;

        if (d->ce_pix && !d->hblank && !d->vblank) {
            uint32_t rgb = d->red << 16 | d->green << 8 | d->blue;
            line.push_back(rgb);
            vcrc = mix(vcrc, rgb);
        }
        if (game >= 0) acrc = mix(acrc, (uint32_t)d->audio_l << 16 | d->audio_r);
        if (d->hblank && !phb && !line.empty()) { cur.push_back(line); line.clear(); }
        phb = d->hblank;
        if (d->vsync && !pvs) {
            if (!cur.empty()) {
                if (game < 0) {
                    menu_frames++;
                    if (menu_frames % 30 == 0) { char n[64]; snprintf(n, sizeof n, "/menu%03d.ppm", menu_frames); write_ppm(outdir + n, cur); }
                } else {
                    game++;
                    printf("frame %d video %08X audio %08X\n", game, vcrc, acrc);
                    // RESETAT=n -- press the reset button (not power) after game
                    // frame n: the menu's core must be held until the saves
                    // the game made are on the card
                    if (getenv("RESETAT") && game == atoi(getenv("RESETAT"))) {
                        long w0 = sd.writes;
                        printf("reset at game frame %d: saves %d%d%d (failed, waiting, armed), %ld SD writes so far\n",
                               game, d->save_led >> 2 & 1, d->save_led >> 1 & 1, d->save_led & 1, w0);
                        d->reset = 1;
                        for (int i = 0; i < 4000; i++) step();
                        d->reset = 0;
                        long t0 = vid;
                        while (d->core_held && vid - t0 < 4L * 57272727) step();
                        printf("reset: menu's core released after %.3f s; %ld blocks written meanwhile; saves %d%d%d\n",
                               (vid - t0) / 57.272727e6, sd.writes - w0,
                               d->save_led >> 2 & 1, d->save_led >> 1 & 1, d->save_led & 1);
                        if (d->save_led & 2) { printf("FAIL: saves still waiting after the reset\n"); fails++; }
                        game = game_frames;
                    }
                    // DUMP=first:last -- write those game frames as OUTDIR/gNNN.ppm
                    if (getenv("DUMP")) {
                        int a0 = 0, a1 = -1;
                        sscanf(getenv("DUMP"), "%d:%d", &a0, &a1);
                        if (game >= a0 && game <= a1) { char n[64]; snprintf(n, sizeof n, "/g%03d.ppm", game); write_ppm(outdir + n, cur); }
                    }
                    if (game == game_frames) write_ppm(outdir + "/last.ppm", cur);
                }
            }
            cur.clear();
            vcrc = 0; acrc = 0;
        }
        pvs = d->vsync;
    }
    (void)launch_vid;
    printf("%ld SD block writes; saves %d%d%d (failed, waiting, armed)\n", sd.writes,
           d->save_led >> 2 & 1, d->save_led >> 1 & 1, d->save_led & 1);
    if (d->save_led & 4) { printf("FAIL: a save write failed\n"); fails++; }
    printf("%d SRAM write errors\n", sram_errors);
    if (game < 0) fails++;
    printf("%s: console flow\n", (fails || sram_errors) ? "FAIL" : "PASS");
    delete d;
    return (fails || sram_errors) ? 1 : 0;
}
