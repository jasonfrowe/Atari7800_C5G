// hdmi_timing at its defaults (1280x720p60, CEA-861 VIC 4): two whole
// frames, every count checked.
#include "Vhdmi_timing.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>

static int fails = 0;
#define CHECK(c, ...) do { if (!(c)) { printf("FAIL: " __VA_ARGS__); printf("\n"); fails++; } } while (0)

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    Vhdmi_timing *t = new Vhdmi_timing;
    auto tick = [&]() { t->clk = 0; t->eval(); t->clk = 1; t->eval(); };

    t->rst = 1;
    for (int i = 0; i < 4; i++) tick();
    t->rst = 0;

    const int HT = 1650, VT = 750;
    // Find the first frame_start
    int guard = 0;
    while (!t->frame_start && guard++ < HT * VT * 2) tick();
    CHECK(t->frame_start, "no frame_start");

    for (int frame = 0; frame < 2; frame++) {
        long de_count = 0;
        int hs_lines = 0, vs_clocks = 0;
        for (int v = 0; v < VT; v++) {
            int de_line = 0, hs_len = 0, hs_start = -1, de_first = -1;
            for (int h = 0; h < HT; h++) {
                CHECK(t->x == h && t->y == v, "frame %d: x/y %d,%d expected %d,%d", frame, t->x, t->y, h, v);
                CHECK(t->frame_start == (h == 0 && v == 0), "frame_start at %d,%d", h, v);
                if (t->de) { de_count++; de_line++; if (de_first < 0) de_first = h; }
                if (t->hs) { if (hs_start < 0) hs_start = h; hs_len++; }
                if (t->vs) vs_clocks++;
                bool want_de = h < 1280 && v < 720;
                CHECK(t->de == want_de, "de at %d,%d", h, v);
                bool want_hs = h >= 1280 + 110 && h < 1280 + 110 + 40;
                CHECK(t->hs == want_hs, "hs at %d,%d", h, v);
                bool want_vs = v >= 720 + 5 && v < 720 + 5 + 5;
                CHECK(t->vs == want_vs, "vs at %d,%d", h, v);
                if (fails > 20) { printf("too many failures\n"); return 1; }
                tick();
            }
            CHECK(hs_len == 40 && hs_start == 1390, "line %d: hs %d long from %d", v, hs_len, hs_start);
            if (v < 720) CHECK(de_line == 1280 && de_first == 0, "line %d: de %d", v, de_line);
            if (hs_len) hs_lines++;
        }
        CHECK(de_count == 1280L * 720, "frame %d: %ld active pixels", frame, de_count);
        CHECK(vs_clocks == 5 * HT, "frame %d: vs %d clocks", frame, vs_clocks);
        CHECK(hs_lines == VT, "frame %d: %d lines with hs", frame, hs_lines);
    }
    printf("%s: hdmi_timing 1280x720p60, 2 frames (%d failures)\n", fails ? "FAIL" : "PASS", fails);
    delete t;
    return fails ? 1 : 0;
}
