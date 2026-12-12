// SD card in SPI mode at its pins, backed by an image file: CMD0/8/55/41/58/
// 16/17/24. From AstroCart V4's sim/multicart/tb.cpp (GPL-3.0), unchanged.
#pragma once
#include <cstdio>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <deque>

struct SDCard {
    FILE *img = nullptr;
    bool hc = true, idle = true, appcmd = false;
    int acmd_left = 3;
    int prev_sck = 0, bitn = 0, cn = 0, miso = 1;
    uint8_t rxsh = 0, txb = 0xFF, cmd[6];
    std::deque<uint8_t> txq;
    long reads = 0, writes = 0, fast_edges = 0;
    int wstate = 0, wcount = 0;      // CMD24: 1 waiting for the data token, 2 taking 512 + 2 bytes
    uint32_t wlba = 0;
    uint8_t wbuf[514];

    void process() {
        int idx = cmd[0] & 0x3F;
        uint32_t arg = (cmd[1] << 24) | (cmd[2] << 16) | (cmd[3] << 8) | cmd[4];
        txq.push_back(0xFF);
        uint8_t i = idle ? 1 : 0;
        bool app = appcmd;
        appcmd = false;
        switch (idx) {
        case 0: idle = true; txq.push_back(1); break;
        case 8: txq.push_back(i); txq.push_back(0); txq.push_back(0); txq.push_back(1); txq.push_back(0xAA); break;
        case 55: appcmd = true; txq.push_back(i); break;
        case 41:
            if (app && --acmd_left <= 0) idle = false;
            txq.push_back(idle ? 1 : 0);
            break;
        case 58:
            txq.push_back(i);
            txq.push_back(hc ? 0xC0 : 0x80); txq.push_back(0xFF); txq.push_back(0x80); txq.push_back(0);
            break;
        case 16: txq.push_back(i); break;
        case 17: {
            if (idle || (!hc && (arg & 511))) { txq.push_back(0x04 | i); break; }
            uint32_t lba = hc ? arg : arg / 512;
            uint8_t buf[512];
            memset(buf, 0, sizeof buf);
            fseek(img, (long)lba * 512, SEEK_SET);
            size_t got = fread(buf, 1, 512, img);
            (void)got;
            txq.push_back(0);
            for (int k = 2 + rand() % 30; k > 0; k--) txq.push_back(0xFF);
            txq.push_back(0xFE);
            for (int k = 0; k < 512; k++) txq.push_back(buf[k]);
            txq.push_back(0x12); txq.push_back(0x34);
            reads++;
            break;
        }
        case 24: {
            if (idle || (!hc && (arg & 511))) { txq.push_back(0x04 | i); break; }
            wlba = hc ? arg : arg / 512;
            txq.push_back(0);
            wstate = 1;
            break;
        }
        default: txq.push_back(0x04 | i); break;
        }
    }
    void tick(int cs, int sck, int mosi) {
        if (cs) { cn = 0; txq.clear(); wstate = 0; }
        if (sck && !prev_sck) {
            rxsh = (uint8_t)((rxsh << 1) | (mosi & 1));
            if (++bitn == 8) {
                bitn = 0;
                if (!cs && wstate == 1) {
                    if (rxsh == 0xFE) { wstate = 2; wcount = 0; }
                } else if (!cs && wstate == 2) {
                    wbuf[wcount++] = rxsh;
                    if (wcount == 514) {
                        fseek(img, (long)wlba * 512, SEEK_SET);
                        fwrite(wbuf, 1, 512, img);
                        fflush(img);
                        writes++;
                        wstate = 0;
                        txq.push_back(0xE5);                                  // data accepted
                        for (int k = 20 + rand() % 60; k > 0; k--) txq.push_back(0x00);   // busy
                    }
                } else if (!cs && (cn || (rxsh & 0xC0) == 0x40)) {
                    cmd[cn++] = rxsh;
                    if (cn == 6) { cn = 0; process(); }
                }
            }
        } else if (!sck && prev_sck) {
            if (bitn == 0) {
                txb = 0xFF;
                if (!txq.empty()) { txb = txq.front(); txq.pop_front(); }
            }
            miso = (txb >> (7 - bitn)) & 1;
        }
        prev_sck = sck;
    }
};
