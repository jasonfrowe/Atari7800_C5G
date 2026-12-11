// i2s_tx + tone, received the way an I2S receiver does: data sampled on
// SCLK's rising edge; a word's MSB is the second bit after LRCLK changes
// (low = left). Checks SCLK = MCLK/4, LRCLK = MCLK/256, and that the left
// channel is the 1 kHz table, sample after sample, with the right channel
// equal to it (or zero when muted).
#include "Vi2s_m1.h"
#include "verilated.h"
#include <cmath>
#include <cstdio>
#include <cstdint>
#include <vector>

static int fails = 0;
#define CHECK(c, ...) do { if (!(c)) { printf("FAIL: " __VA_ARGS__); printf("\n"); fails++; } } while (0)

static int16_t table_val(int i) { return (int16_t)lround(16384.0 * sin(2 * M_PI * i / 48.0)); }

static void run(bool mute) {
    Vi2s_m1 *d = new Vi2s_m1;
    auto tick = [&]() { d->mclk = 0; d->eval(); d->mclk = 1; d->eval(); };
    d->mute = mute;
    d->rst = 1;
    for (int i = 0; i < 8; i++) tick();
    d->rst = 0;

    int psclk = d->sclk, plr = d->lrclk;
    long t = 0, last_rise = -1, last_lr = -1;
    int sinceLR = 0;
    uint32_t sh = 0;
    std::vector<int16_t> L, R;
    for (int n = 0; n < 256 * 200; n++) {
        tick(); t++;
        int sclk = d->sclk, lr = d->lrclk;
        if (!psclk && sclk) {
            if (last_rise >= 0 && t > 300) CHECK(t - last_rise == 4, "SCLK period %ld", t - last_rise);
            last_rise = t;
            if (lr != plr) {                       // LRCLK changed: this bit is the old word's last slot
                if (last_lr >= 0 && t > 600) CHECK(t - last_lr == 128, "LRCLK half period %ld", t - last_lr);
                last_lr = t;
                if (sinceLR > 0) {
                    int16_t w = (int16_t)(sh >> 16 & 0xFFFF);
                    // the word that just ended belonged to channel plr
                    (plr ? R : L).push_back(w);
                }
                sinceLR = 0; sh = 0;
                plr = lr;
            }
            sinceLR++;
            // bits 2..17 after the change are the word, MSB first
            if (sinceLR >= 2 && sinceLR <= 17) sh |= (uint32_t)d->sd << (31 - (sinceLR - 2));
        }
        psclk = sclk;
    }
    // Skip the first frames (reset, pipeline), then find the phase
    int start = 4, k0 = -1;
    for (int k = 0; k < 48; k++) if (L[start] == table_val(k) && L[start + 1] == table_val((k + 1) % 48)) { k0 = k; break; }
    CHECK(k0 >= 0, "left channel does not match the table");
    if (k0 >= 0) {
        int bad = 0;
        for (size_t i = start; i < L.size(); i++) {
            int16_t want = table_val((k0 + (i - start)) % 48);
            if (L[i] != want) bad++;
        }
        CHECK(bad == 0, "%d left samples wrong", bad);
    }
    int rbad = 0;
    for (size_t i = start; i < R.size() && i < L.size(); i++) {
        int16_t want = mute ? 0 : L[i];
        if (R[i] != want) rbad++;
    }
    CHECK(rbad == 0, "%d right samples wrong (mute %d)", rbad, mute);
    printf("%s: %zu left, %zu right samples\n", mute ? "muted right" : "both", L.size(), R.size());
    delete d;
}

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    run(false);
    run(true);
    printf("%s: i2s_tx + tone (%d failures)\n", fails ? "FAIL" : "PASS", fails);
    return fails ? 1 : 0;
}
