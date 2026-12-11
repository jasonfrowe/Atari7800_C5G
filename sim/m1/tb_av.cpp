// av_init + i2c_master against bit-level models of the two I2C slaves:
// an ADV7513 (0x39: register file, read-only revision, HPD bit, clock
// stretching after every acknowledge) and an SSM2603 (0x1A: 7-bit register
// + 9-bit data words). The expected writes below are written out from the
// datasheets, independently of av_init's table.
//
// Built with CLK_HZ = 4 MHz, I2C_HZ = 100 kHz (10 clocks a quarter bit),
// MS = 400 clocks per "millisecond".
//
//   A: normal start-up; then HPD changes; then the ADV7513 "powers down"
//      (as when HPD drops) and must be set up again, without the codec.
//   B: the ADV7513 does not answer for the first 500 ms (the codec is set
//      up meanwhile: 200 ms start-up wait, its table, its 100 ms VMID
//      wait), then does.
#include "Vav_init.h"
#include "verilated.h"
#include <cstdio>
#include <cstdint>
#include <vector>

static const int MS = 400;
static int fails = 0;
#define CHECK(c, ...) do { if (!(c)) { printf("FAIL: " __VA_ARGS__); printf("\n"); fails++; } } while (0)

struct Write { long t; int dev; int a; int d; };   // ADV: a = register; SSM: a = register, d = 9 bits

struct Slave {
    int addr;
    bool present = true;
    bool ssm;                       // 9-bit words
    uint8_t regs[256] = {0};
    uint16_t sregs[16] = {0};
    bool hpd_pin = false;
    int stretch = 0;                // clocks to hold SCL low after each ACK
    // protocol state
    enum { IDLE, ADDR, ACK, RX, TX, MACK } st = IDLE;
    int bits = 0, nbyte = 0;
    uint8_t sh = 0, ptr = 0, first = 0;
    bool rw = false, sda_low = false, after_ack_rx = false;
    int hold = 0;
    std::vector<Write> *log;

    uint8_t read_reg(uint8_t r) {
        if (r == 0x00) return 0x13;
        if (r == 0x42) return (regs[0x42] & ~0x40) | (hpd_pin ? 0x40 : 0);
        return regs[r];
    }
    void start() { st = ADDR; bits = 0; sh = 0; nbyte = 0; sda_low = false; }
    void stop()  { st = IDLE; sda_low = false; }
    void rise(bool sda, long t) {
        if (st == ADDR || st == RX) { sh = (sh << 1) | sda; bits++; }
        else if (st == MACK) { if (sda) st = IDLE; }       // NACK: master is done
        (void)t;
    }
    void fall(long t) {
        if ((st == ADDR || st == RX) && bits == 8) {
            if (st == ADDR) {
                if ((sh >> 1) != addr || !present) { st = IDLE; return; }
                rw = sh & 1;
            } else {
                if (nbyte == 0) { first = sh; ptr = sh; }
                else if (ssm) {
                    int r = first >> 1, d = ((first & 1) << 8) | sh;
                    if (r < 16) sregs[r] = d;
                    log->push_back({t, addr, r, d});
                } else {
                    if (ptr != 0x00) regs[ptr] = sh;
                    log->push_back({t, addr, ptr, sh});
                    ptr++;
                }
                nbyte++;
            }
            sda_low = true;                                // acknowledge
            after_ack_rx = !(st == ADDR && rw);
            st = ACK;
            return;
        }
        if (st == ACK) {
            sda_low = false;
            hold = stretch;
            if (after_ack_rx) { st = RX; bits = 0; sh = 0; }
            else { st = TX; bits = 0; sh = read_reg(ptr); sda_low = !(sh & 0x80); }
            return;
        }
        if (st == TX) {
            bits++;
            if (bits < 8) sda_low = !((sh >> (7 - bits)) & 1);
            else { sda_low = false; st = MACK; }
        }
    }
};

struct Bench {
    Vav_init *d;
    Slave adv, ssm;
    std::vector<Write> log;
    long t = 0;
    bool pscl = true, psda = true;

    Bench() {
        d = new Vav_init;
        adv.addr = 0x39; adv.ssm = false; adv.stretch = 7; adv.log = &log;
        adv.regs[0x41] = 0x50;
        ssm.addr = 0x1A; ssm.ssm = true; ssm.log = &log;
        d->rst = 1; d->scl_i = 1; d->sda_i = 1;
        for (int i = 0; i < 4; i++) step();
        d->rst = 0;
    }
    void step() {
        d->clk = 0; d->eval(); d->clk = 1; d->eval();
        t++;
        if (adv.hold) adv.hold--;
        bool scl = d->scl_o && adv.hold == 0;
        bool sda = d->sda_o && !adv.sda_low && !ssm.sda_low;
        if (pscl && scl && psda && !sda) { adv.start(); ssm.start(); }
        else if (pscl && scl && !psda && sda) { adv.stop(); ssm.stop(); }
        else if (!pscl && scl) { adv.rise(sda, t); ssm.rise(sda, t); }
        else if (pscl && !scl) { adv.fall(t); ssm.fall(t); }
        // the slaves' own drive takes effect from now on
        sda = d->sda_o && !adv.sda_low && !ssm.sda_low;
        scl = d->scl_o && adv.hold == 0;
        d->scl_i = scl; d->sda_i = sda;
        pscl = scl; psda = sda;
    }
    void run_ms(int ms) { for (long i = 0; i < (long)ms * MS; i++) step(); }
};

static const int adv_expect[][2] = {
    {0xD6, 0xC0}, {0x41, 0x10},
    {0x98, 0x03}, {0x9A, 0xE0}, {0x9C, 0x30}, {0x9D, 0x61}, {0xA2, 0xA4}, {0xA3, 0xA4}, {0xE0, 0xD0}, {0xF9, 0x00},
    {0x15, 0x20}, {0x16, 0x30}, {0x17, 0x02}, {0xAF, 0x16}, {0x55, 0x00}, {0x56, 0x28},
    {0x01, 0x00}, {0x02, 0x18}, {0x03, 0x00}, {0x0A, 0x01}, {0x0B, 0x0E}, {0x0C, 0x84}, {0x14, 0x02}, {0x73, 0x01},
};
static const int ssm_expect[][2] = {   // register, 9-bit value
    {15, 0x000}, {6, 0x072}, {0, 0x117}, {4, 0x012}, {5, 0x000}, {7, 0x002}, {8, 0x000}, {9, 0x001}, {6, 0x062},
};
static const int NADV = sizeof(adv_expect) / sizeof(adv_expect[0]);
static const int NSSM = sizeof(ssm_expect) / sizeof(ssm_expect[0]);

static void check_adv_writes(const std::vector<Write> &log, size_t from, const char *what) {
    int k = 0;
    for (size_t i = from; i < log.size(); i++) {
        if (log[i].dev != 0x39) continue;
        if (k < NADV) CHECK(log[i].a == adv_expect[k][0] && log[i].d == adv_expect[k][1],
                            "%s: ADV write %d is %02X=%02X, expected %02X=%02X", what, k,
                            log[i].a, log[i].d, adv_expect[k][0], adv_expect[k][1]);
        k++;
    }
    CHECK(k == NADV, "%s: %d ADV writes, expected %d", what, k, NADV);
}

static void scenario_a() {
    Bench b;
    long guard = 0;
    while (!(b.d->adv_ok && b.d->codec_ok) && guard++ < 2000L * MS) b.step();
    CHECK(b.d->adv_ok && b.d->codec_ok, "A: not set up after %ld clocks", guard);
    CHECK(!b.d->err, "A: err set");
    CHECK(b.d->adv_rev == 0x13, "A: revision %02X", b.d->adv_rev);

    check_adv_writes(b.log, 0, "A");
    long t_first = -1, t_r8 = -1, t_r9 = -1;
    int k = 0;
    for (auto &w : b.log) {
        if (t_first < 0) t_first = w.t;
        if (w.dev != 0x1A) continue;
        if (k < NSSM) CHECK(w.a == ssm_expect[k][0] && w.d == ssm_expect[k][1],
                            "A: SSM write %d is R%d=%03X, expected R%d=%03X", k, w.a, w.d, ssm_expect[k][0], ssm_expect[k][1]);
        if (w.a == 8) t_r8 = w.t;
        if (w.a == 9) t_r9 = w.t;
        k++;
    }
    CHECK(k == NSSM, "A: %d SSM writes, expected %d", k, NSSM);
    CHECK(t_first >= 200L * MS, "A: first write at %ld, before 200 ms", t_first);
    CHECK(t_r9 - t_r8 >= 100L * MS, "A: Active %ld clocks after R8, less than 100 ms", t_r9 - t_r8);
    CHECK(b.adv.regs[0x41] == 0x10 && b.adv.regs[0xAF] == 0x16, "A: ADV registers 41=%02X AF=%02X", b.adv.regs[0x41], b.adv.regs[0xAF]);
    CHECK(b.ssm.sregs[6] == 0x062 && b.ssm.sregs[9] == 0x001, "A: SSM R6=%03X R9=%03X", b.ssm.sregs[6], b.ssm.sregs[9]);

    // HPD follows the pin within a watch period or two
    b.adv.hpd_pin = true;  b.run_ms(250);
    CHECK(b.d->hpd, "A: hpd not seen");
    b.adv.hpd_pin = false; b.run_ms(250);
    CHECK(!b.d->hpd, "A: hpd drop not seen");

    // The ADV7513 powers down (as when HPD drops): set up again, codec untouched
    size_t mark = b.log.size();
    b.adv.regs[0x41] = 0x50;
    b.adv.regs[0x15] = 0x00;
    b.run_ms(300);
    check_adv_writes(b.log, mark, "A re-setup");
    int ssm_again = 0;
    for (size_t i = mark; i < b.log.size(); i++) if (b.log[i].dev == 0x1A) ssm_again++;
    CHECK(ssm_again == 0, "A: codec written again (%d)", ssm_again);
    CHECK(b.adv.regs[0x41] == 0x10 && b.adv.regs[0x15] == 0x20 && b.d->adv_ok, "A: not set up again");
    CHECK(!b.d->err, "A: err set at the end");
    printf("A: %zu writes logged, revision %02X\n", b.log.size(), b.d->adv_rev);
}

static void scenario_b() {
    Bench b;
    b.adv.present = false;
    b.run_ms(500);
    CHECK(!b.d->adv_ok, "B: adv_ok without an ADV7513");
    CHECK(b.d->codec_ok, "B: codec not set up while the ADV7513 is absent");
    CHECK(b.d->err, "B: err not set");
    b.adv.present = true;
    b.run_ms(300);
    CHECK(b.d->adv_ok, "B: ADV7513 not set up once present");
    CHECK(b.adv.regs[0x41] == 0x10, "B: 41=%02X", b.adv.regs[0x41]);
    printf("B: ADV7513 absent 500 ms, then set up\n");
}

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    scenario_a();
    scenario_b();
    printf("%s: av_init + i2c_master (%d failures)\n", fails ? "FAIL" : "PASS", fails);
    return fails ? 1 : 0;
}
