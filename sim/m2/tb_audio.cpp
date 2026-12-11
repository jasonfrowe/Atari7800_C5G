// audio_bridge with the core clock (14.318 MHz) and MCLK (12.288 MHz)
// unrelated, a request every 256 MCLKs as i2s_tx makes them.
//   A: a 1 kHz square wave (unsigned 0x2000 / 0x6000) on the left, a steady
//      0x9000 on the right. After settling: left averages ~0 (DC blocked),
//      swings about +-0x2000, crosses zero 1000 times a second; right ~0.
//   B: a slow rising ramp (the DC blocker turns it into a small steady
//      value): no step between 48 kHz samples larger than 64, i.e. no
//      half-old, half-new words from the clock crossing.
#include "Vaudio_bridge.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>
#include <vector>

static int fails = 0;
#define CHECK(c, ...) do { if (!(c)) { printf("FAIL: " __VA_ARGS__); printf("\n"); fails++; } } while (0)

static void run(int mode) {
    Vaudio_bridge *d = new Vaudio_bridge;
    const double TS = 1e6 / 14.318182, TM = 1e6 / 12.288;
    double ts = 0, tm = 0, t = 0;
    long mclks = 0;
    std::vector<int> L, R;
    d->rst_a = 1;
    while (L.size() < 48000) {
        if (ts <= tm) {
            t = ts;
            if (mode == 0) {
                long half = (long)(t / 0.5e9);                          // 0.5 ms halves
                d->core_l = (half % 2) ? 0x6000 : 0x2000;
                d->core_r = 0x9000;
            } else {
                d->core_l = d->core_r = (uint16_t)(0x1000 + (long)(t / 1e12 * 40000.0));  // ~40000/s
            }
            d->clk_sys = 1; d->eval(); d->clk_sys = 0; d->eval();
            ts += TS;
        } else {
            mclks++;
            if (mclks == 20) d->rst_a = 0;
            d->req = (mclks % 256) == 200;
            d->mclk = 1; d->eval(); d->mclk = 0; d->eval();
            if ((mclks % 256) == 255 && !d->rst_a) {        // i2s_tx takes the words here
                L.push_back((int16_t)d->left); R.push_back((int16_t)d->right);
            }
            tm += TM;
        }
    }
    if (mode == 0) {
        long s = 0, sr = 0; int mx = -99999, mn = 99999, zc = 0;
        for (size_t i = 24000; i < L.size(); i++) {          // the last 0.5 s
            s += L[i]; sr += R[i];
            if (L[i] > mx) mx = L[i];
            if (L[i] < mn) mn = L[i];
            if (L[i - 1] < 0 && L[i] >= 0) zc++;
        }
        double mean = s / 24000.0, rmean = sr / 24000.0;
        printf("A: left mean %.0f, min %d, max %d, rising zero crossings in 0.5 s %d; right mean %.0f\n", mean, mn, mx, zc, rmean);
        CHECK(abs((int)mean) < 400, "left DC %.0f", mean);
        CHECK(mx > 0x1C00 && mx < 0x2800 && mn < -0x1C00 && mn > -0x2800, "left swing %d..%d", mn, mx);
        CHECK(zc >= 498 && zc <= 502, "left %d cycles in 0.5 s", zc);
        CHECK(abs((int)rmean) < 400, "right DC %.0f", rmean);
    } else {
        // the DC blocker turns a ramp into a small steady value; it must not jump
        int jumps = 0;
        for (size_t i = 2000; i < L.size(); i++) if (abs(L[i] - L[i - 1]) > 64) jumps++;
        printf("B: ramp: %d jumps over 64\n", jumps);
        CHECK(jumps == 0, "%d jumps in the ramp output", jumps);
    }
    delete d;
}

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    run(0);
    run(1);
    printf("%s: audio_bridge (%d failures)\n", fails ? "FAIL" : "PASS", fails);
    return fails ? 1 : 0;
}
