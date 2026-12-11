// ============================================================================
// i2s_tx -- I2S master transmitter, 16-bit stereo in 32-bit slots.
//
// Runs on MCLK = 256 fs (12.288 MHz for 48 kHz). SCLK = MCLK / 4 = 64 fs,
// LRCLK = MCLK / 256 = fs, low for the left channel. Standard I2S: each
// word's MSB comes one SCLK after the LRCLK change; the rest of each
// 32-bit slot is zero. Outputs change together just after SCLK falls; the
// receiver samples on the rising edge.
//
// `req` pulses once per frame, 55 MCLKs before the frame ends; `left` and
// `right` must be valid by the end of the frame, and are held for all of
// the next one.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module i2s_tx (
    input  wire        mclk,
    input  wire        rst,
    input  wire [15:0] left,
    input  wire [15:0] right,
    output reg         req,
    output reg         sclk,
    output reg         lrclk,
    output reg         sd
);
    reg [7:0]  cnt;                 // [7:2] = slot 0..63, [1:0] = MCLK within a slot
    reg [15:0] l_r, r_r;

    wire [7:0] nxt  = cnt + 1'd1;
    wire [5:0] slot = nxt[7:2];     // the slot whose bit goes out next
    wire [4:0] pos  = slot[4:0];    // position within the channel's 32 slots
    wire [15:0] word = slot[5] ? r_r : l_r;
    // Bit for position p: MSB at p = 1 ... LSB at p = 16, zero elsewhere
    wire [3:0]  idx  = 4'd0 - pos[3:0];            // 16 - p: 15..0 for p = 1..16
    wire        bitv = (pos >= 5'd1 && pos <= 5'd16) ? word[idx] : 1'b0;

    always @(posedge mclk) begin
        req <= 1'b0;
        if (rst) begin
            cnt   <= 8'd0;
            sclk  <= 1'b0;
            lrclk <= 1'b0;
            sd    <= 1'b0;
            l_r   <= 16'd0;
            r_r   <= 16'd0;
        end else begin
            cnt  <= nxt;
            sclk <= nxt[1];
            if (cnt[1:0] == 2'd3) begin            // SCLK falls: next slot's values
                lrclk <= slot[5];
                sd    <= bitv;
            end
            if (cnt == 8'd200) begin                // ask for the next frame's samples
                req <= 1'b1;
            end
            if (cnt == 8'd255) begin                // the frame ends: take them (slot 0
                l_r <= left;                        // carries no data bit, so nothing
                r_r <= right;                       // being sent changes)
            end
        end
    end
endmodule
