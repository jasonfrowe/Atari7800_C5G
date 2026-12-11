// test_pattern after hdmi_timing: every pixel of frames 2..5 against a C++
// model written with plain divisions (the RTL uses counters).
#include "Vpattern_m1.h"
#include "verilated.h"
#include <cstdio>
#include <cstdint>

static int fails = 0;

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    Vpattern_m1 *d = new Vpattern_m1;
    auto tick = [&]() { d->clk = 0; d->eval(); d->clk = 1; d->eval(); };
    d->rst = 1; for (int i = 0; i < 4; i++) tick(); d->rst = 0;

    int bx = 0, by = 0, dx = 1, dy = 1, frames = 0;
    const uint32_t bars[8] = {0xFFFFFF, 0xFFFF00, 0x00FFFF, 0x00FF00, 0xFF00FF, 0xFF0000, 0x0000FF, 0x000000};
    long checked = 0;
    bool was0 = false;
    for (long n = 0; n < 1650L * 750 * 6; n++) {
        tick();
        int x = d->x_d, y = d->y_d;
        bool at0 = x == 0 && y == 0;
        bool new_frame = at0 && !was0;     // after reset (0,0) lasts two clocks
        was0 = at0;
        if (new_frame) {
            // the pattern moved the square at this frame's start
            frames++;
            if (dx) { if (bx == 1248) dx = 0; else bx++; } else { if (bx == 0) dx = 1; else bx--; }
            if (dy) { if (by == 688)  dy = 0; else by++; } else { if (by == 0)  dy = 1; else by--; }
        }
        if (frames < 2) continue;
        uint32_t want;
        if (!d->de_d) want = 0;
        else if (x == 0 || x == 1279 || y == 0 || y == 719) want = 0xFFFFFF;
        else if (x >= bx && x < bx + 32 && y >= by && y < by + 32) want = 0xFF8000;
        else if (y < 300) want = bars[x / 160];
        else if (y < 360) { int r = x / 5; want = r << 16 | r << 8 | r; }
        else want = ((x / 4) % 2 ^ (y / 3) % 2) ? 0xC0C0C0 : 0x202020;
        checked++;
        if (d->rgb != want && fails++ < 10)
            printf("FAIL: frame %d pixel %d,%d: %06X, expected %06X\n", frames, x, y, d->rgb, want);
    }
    printf("%s: test_pattern, %ld pixels over %d frames (%d failures)\n", fails ? "FAIL" : "PASS", checked, frames - 1, fails);
    return fails ? 1 : 0;
}
