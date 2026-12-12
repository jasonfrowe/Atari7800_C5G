// av_sim: the core (ideal ROM, as tb_core) and the frame buffer, with the
// core clocks (57.27 / 14.32 MHz) and the HDMI pixel clock (74.25 MHz) at
// their real rates. Saves the 720p output frames in a range.
//   ./obj_hdmi/Vav_sim GAME OUTDIR FIRST LAST [RESET_FROM RESET_TO]
// (frames counted at the HDMI side; the console Reset switch is held over
// the given core frames, counted from the core's vsync)
#include "Vav_sim.h"
#include "verilated.h"
#include <cstdio>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

int main(int argc, char **argv) {
    if (argc < 5) { fprintf(stderr, "usage\n"); return 2; }
    Verilated::commandArgs(argc, argv);
    FILE *f = fopen(argv[1], "rb");
    std::vector<uint8_t> file; int c;
    while ((c = fgetc(f)) != EOF) file.push_back((uint8_t)c);
    fclose(f);
    bool is78 = file.size() >= 128 && memcmp(&file[1], "ATARI7800", 9) == 0;
    std::vector<uint8_t> rom(file.begin() + (is78 ? 128 : 0), file.end());
    std::string outdir = argv[2];
    int first = atoi(argv[3]), last = atoi(argv[4]);
    int r0 = argc > 6 ? atoi(argv[5]) : -1, r1 = argc > 6 ? atoi(argv[6]) : -1;

    Vav_sim *d = new Vav_sim;
    d->tia_mode = !is78;
    d->cart_size = rom.size();
    std::vector<uint8_t> cartram(1 << 18, 0);
    const double TV = 1e6 / 57.272727, TH = 1e6 / 74.25;
    double tv = 0, th = 0;
    long vid = 0;
    int hframes = 0, cframes = 0, pvs_core = 0, pvs_h = 0;
    std::vector<uint8_t> img(1280 * 720 * 3);
    int X = 0, Y = 0;
    bool started = false;
    d->reset = 1; d->rst_video = 1;
    while (hframes <= last) {
        if (tv <= th) {
            bool sys_rise = (vid % 4) == 0;
            d->clk_vid = 1; if (sys_rise) d->clk_sys = 1;
            d->eval();
            if (sys_rise) {
                uint32_t a = d->cart_addr;
                d->cart_data = a < rom.size() ? rom[a] : 0xFF;
                uint32_t ra = d->cartram_addr;
                if (d->cartram_wr) cartram[ra] = d->cartram_wrdata;
                d->cartram_data = cartram[ra];
                if (d->vsync && !pvs_core) cframes++;
                pvs_core = d->vsync;
                d->sw_reset = cframes >= r0 && cframes <= r1;
            }
            d->clk_vid = 0; if ((vid % 4) == 2) d->clk_sys = 0;
            d->eval();
            vid++;
            if (vid == 16000) d->reset = 0;
            tv += TV;
        } else {
            d->clk_video = 1; d->eval();
            if (th > 2e6) d->rst_video = 0;
            if (d->hd_vs && !pvs_h) {
                if (started && hframes >= first && hframes <= last) {
                    char n[64]; snprintf(n, sizeof n, "/h%03d.ppm", hframes);
                    FILE *o = fopen((outdir + n).c_str(), "wb");
                    fprintf(o, "P6\n1280 720\n255\n"); fwrite(img.data(), 1, img.size(), o); fclose(o);
                }
                if (started) hframes++;
                started = true; X = 0; Y = 0;
            }
            pvs_h = d->hd_vs;
            if (d->hd_de && Y < 720) {
                uint32_t p = d->hd_rgb;
                uint8_t *q = &img[(Y * 1280 + X) * 3];
                q[0] = p >> 16; q[1] = p >> 8; q[2] = p;
                if (++X == 1280) { X = 0; Y++; }
            }
            d->clk_video = 0; d->eval();
            th += TH;
        }
    }
    printf("%d HDMI frames, %d core frames\n", hframes, cframes);
    return 0;
}
