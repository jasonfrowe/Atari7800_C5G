// ============================================================================
// audio_bridge -- the core's audio (clk_sys, unsigned 16 bit, as the MiSTer
// wrapper declares it: AUDIO_S = 0) to 48 kHz signed samples for i2s_tx.
//
//   clk_sys:  to signed (MSB inverted, as MiSTer's audio_out does), then a
//             first-order low-pass, y += (x - y) / 128 every clock:
//             -3 dB at about 17.8 kHz, against aliasing at 48 kHz.
//   handshake: i2s_tx's `req` (MCLK domain) toggles a flag; clk_sys sees it
//             (two flops), copies both channels into hold registers and
//             toggles an answer; the MCLK side sees that (two flops) and
//             takes the held words, which no longer change. About 0.5 us in
//             all, well inside the 4.5 us i2s_tx allows.
//   MCLK:     a DC blocker, y = x - x' + y' * (1 - 1/1024) at 48 kHz
//             (about 7.5 Hz): the core's silence is not mid-scale.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module audio_bridge (
    input  wire        clk_sys,
    input  wire [15:0] core_l,      // unsigned
    input  wire [15:0] core_r,

    input  wire        mclk,
    input  wire        rst_a,       // MCLK domain
    input  wire        req,         // from i2s_tx
    output reg  [15:0] left,        // signed, for i2s_tx
    output reg  [15:0] right
);
    // ---- clk_sys: low-pass ----
    reg signed [23:0] lp_l = 24'sd0, lp_r = 24'sd0;   // 16.8 fixed point
    wire signed [23:0] x_l = {~core_l[15], core_l[14:0], 8'd0};
    wire signed [23:0] x_r = {~core_r[15], core_r[14:0], 8'd0};
    always @(posedge clk_sys) begin
        lp_l <= lp_l + ((x_l - lp_l) >>> 7);
        lp_r <= lp_r + ((x_r - lp_r) >>> 7);
    end

    // ---- handshake ----
    reg req_t = 1'b0;               // MCLK: toggles per request
    always @(posedge mclk) if (req) req_t <= ~req_t;

    reg [2:0]  req_s = 3'd0;        // clk_sys: synchroniser + edge
    reg        ack_t = 1'b0;
    reg [15:0] hold_l, hold_r;
    always @(posedge clk_sys) begin
        req_s <= {req_s[1:0], req_t};
        if (req_s[2] != req_s[1]) begin
            hold_l <= lp_l[23:8];
            hold_r <= lp_r[23:8];
            ack_t  <= ~ack_t;
        end
    end

    // ---- MCLK: DC blocker, y = (x - x') + y' - y'/1024, in 20.16 ----
    reg [2:0] ack_s = 3'd0;         // synchroniser + edge
    reg signed [15:0] px_l, px_r;   // previous inputs
    reg signed [35:0] y_l, y_r;
    wire signed [15:0] in_l = hold_l, in_r = hold_r;   // stable once ack is seen
    wire signed [35:0] d_l = {{20{in_l[15]}}, in_l} - {{20{px_l[15]}}, px_l};
    wire signed [35:0] d_r = {{20{in_r[15]}}, in_r} - {{20{px_r[15]}}, px_r};
    wire signed [35:0] n_l = (d_l <<< 16) + y_l - (y_l >>> 10);
    wire signed [35:0] n_r = (d_r <<< 16) + y_r - (y_r >>> 10);

    /* verilator lint_off UNUSEDSIGNAL */
    function automatic [15:0] sat16(input signed [35:0] v);   // v in 20.16 (fraction dropped)
        if (v[35:31] != {5{v[35]}}) sat16 = v[35] ? 16'h8000 : 16'h7FFF;
        else sat16 = v[31:16];
    endfunction
    /* verilator lint_on UNUSEDSIGNAL */

    always @(posedge mclk) begin
        ack_s <= {ack_s[1:0], ack_t};
        if (rst_a) begin
            y_l <= 36'sd0;  y_r <= 36'sd0;
            px_l <= 16'sd0; px_r <= 16'sd0;
            left <= 16'd0;  right <= 16'd0;
        end else if (ack_s[2] != ack_s[1]) begin
            y_l   <= n_l;
            y_r   <= n_r;
            px_l  <= in_l;
            px_r  <= in_r;
            left  <= sat16(n_l);
            right <= sat16(n_r);
        end
    end
endmodule
