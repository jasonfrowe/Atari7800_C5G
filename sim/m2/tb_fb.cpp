// framebuffer: a synthetic picture written with the core's timing (clk_sys
// 14.318 MHz, a pixel every second clock, 320 pixels in a 908-clock line,
// 224 visible lines of 263), read at 1280x720p60 (74.25 MHz). Every
// active output pixel of a whole frame is checked: NWARM[index(X/4, Y/3-8)],
// black above and below the 224 lines.
// Argument "tia": 2600 mode -- 160 pixels a line (one every 4 clocks), 239
// lines, each pixel twice as wide, from the top: NWARM[index(X/8, Y/3)].
#include "Vframebuffer.h"
#include "verilated.h"
#include <cstdio>
#include <cstdint>
#include <string>

static uint32_t pal[256];
static uint8_t idx(int x, int y) { return (uint8_t)(x * 7 + y * 13 + 1); }

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    FILE *f = fopen("rtl/palettes/NWARM.hex", "r");
    if (!f) { printf("no palette\n"); return 2; }
    for (int i = 0; i < 256; i++) if (fscanf(f, "%x", &pal[i]) != 1) return 2;
    fclose(f);

    bool tia = argc > 1 && std::string(argv[1]) == "tia";
    bool narrow = argc > 1 && std::string(argv[1]) == "43";   // 4:3: 3x3, bars of 160
    const int PW = tia ? 160 : 320, PCLK = tia ? 4 : 2, NL = tia ? 239 : 224, TOPL = tia ? 0 : 8;
    Vframebuffer *d = new Vframebuffer;
    const double TS = 1e6 / 14.318182, TV = 1e6 / 74.25;   // periods in ps
    double ts = 0, tv = 0;
    long sys = 0;                                          // clk_sys cycles
    d->rst_video = 1; d->clk_sys = 0; d->clk_video = 0; d->eval();
    long vclk = 0;
    int fails = 0, frames_read = 0, X = 0, Y = 0;
    long checked = 0;
    bool started = false;
    int pvs = 0;
    while (frames_read < 2) {
        if (ts <= tv) {                                   // clk_sys edge
            d->clk_sys = 1; d->eval();
            // the core's outputs change after its clock edge
            long line = (sys / 908) % 263, c = sys % 908;
            d->vblank = !(line >= 20 && line < 20 + NL);
            d->hblank = !(c >= 200 && c < 200 + PW * PCLK);
            d->ce_pix = (c % PCLK) == 0;
            d->tia = tia;
            d->narrow = narrow;
            d->pix_index = (!d->hblank && !d->vblank) ? idx((c - 200) / PCLK, line - 20) : 0x55;
            d->eval();
            d->clk_sys = 0; d->eval();
            sys++; ts += TS;
        } else {                                          // clk_video edge
            d->clk_video = 1; d->eval();
            vclk++;
            if (vclk == 10) d->rst_video = 0;
            // check after two written frames (2 x 263 x 908 clk_sys)
            if (sys > 2L * 263 * 908 + 1000) {
                if (d->vs && !pvs) { if (started) frames_read++; started = true; X = 0; Y = 0; }
                if (started && d->de) {
                    int by = Y / 3 - TOPL;
                    int bx = tia ? X / 8 : X / 4;
                    bool inwin = true;
                    if (narrow) { inwin = X >= 160 && X < 1120; bx = (X - 160) / 3; }
                    uint32_t want = (inwin && by >= 0 && by < NL) ? pal[idx(bx, by)] : (inwin ? pal[0] : 0);
                    if (d->rgb != want && fails++ < 8)
                        printf("FAIL: %d,%d: %06X, expected %06X\n", X, Y, d->rgb, want);
                    checked++;
                    if (++X == 1280) { X = 0; Y++; }
                }
            }
            pvs = d->vs;
            d->eval();
            d->clk_video = 0; d->eval();
            tv += TV;
        }
    }
    printf("%s: framebuffer%s, %ld pixels over %d frames (%d failures)\n", fails ? "FAIL" : "PASS", tia ? " (2600 mode)" : (narrow ? " (4:3)" : ""), checked, frames_read, fails);
    return fails ? 1 : 0;
}
