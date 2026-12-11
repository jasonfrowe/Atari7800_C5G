// ============================================================================
// av_init -- sets up the ADV7513 (HDMI) and the SSM2603 (codec) over I2C,
// then watches the ADV7513.
//
// ADV7513, main map at 0x72 (7-bit 0x39; schematic sheet 14). References:
// ADV7513 Programming Guide Rev. 0 (PG), section 3 (quick start) and
// section 5 (register map).
//   0xD6 = 0xC0  HPD always high (PG 4.2.1), so the part powers up and keeps
//                its registers without depending on the sink's HPD
//   0x41 = 0x10  power up: bit 6 = 0 (PG 4.7)
//   0x98 0x9A 0x9C 0x9D 0xA2 0xA3 0xE0 0xF9: fixed values (PG Table 14)
//   0x15 = 0x20  I2S sampling frequency 48 kHz [7:4]; input ID 0 = 24-bit
//                RGB 4:4:4, separate syncs [3:0] (PG Table 16)
//   0x16 = 0x30  output 4:4:4 [7]; 8 bits [5:4] (style is not used for ID 0)
//   0x17 = 0x02  16:9 [1]; syncs passed through as they are (high active)
//   0xAF = 0x16  HDMI mode [1] (DVI carries no audio); [4], [3:2] defaults
//   0x55 = 0x00  AVI InfoFrame: RGB, no bar or scan data
//   0x56 = 0x28  AVI InfoFrame: 16:9 picture, active format = picture
//   0x01..0x03 = 0x001800  N = 6144 for 48 kHz (PG 4.4.2); CTS automatic
//   0x0A = 0x01  I2S [6:4]; MCLK ratio 256 fs [1:0] (default)
//   0x0B = 0x0E  SPDIF off [7]; SCLK sampled on its rising edge [6];
//                MCLK made inside [5] = 0 (no MCLK wire, PG Table 59);
//                [4:1] fixed default
//   0x0C = 0x84  sampling frequency from register 0x15 [7] (default);
//                channel status from the I2S stream [6] (I2S mode 4 only);
//                I2S0 only [5:2] = 0001; standard I2S [1:0]
//   0x14 = 0x02  channel status word length: 16 bits
//   0x73 = 0x01  Audio InfoFrame: 2 channels
// then reads 0x00 (chip revision) for the LEDs.
//
// SSM2603, address 0x34 (7-bit 0x1A; schematic sheet 13). Words are 7-bit
// register + 9-bit data (datasheet "Register Map", Table 10), sent as
// b1 = reg << 1 | d[8], b2 = d[7:0]. Power-up order from the datasheet:
// power bits, the other registers, wait for VMID, Active, output on.
//   R15 = 0x000  reset
//   R6  = 0x072  power: DAC, ADC, line in on; mic, oscillator, CLKOUT and
//                (for now) the output off
//   R0  = 0x117  line in: both channels together, unmuted, 0 dB
//   R4  = 0x012  analog path: DAC selected, no bypass, line in, mic muted
//   R5  = 0x000  digital path: DAC unmuted, no de-emphasis, ADC high-pass on
//   R7  = 0x002  interface: slave, 16 bits, I2S
//   R8  = 0x000  normal mode, 256 fs, 48 kHz in and out from 12.288 MHz
//                (Table 30)
//   (wait 100 ms) R9 = 0x001 active; R6 = 0x062 output on
//
// Then every 100 ms: read ADV7513 0x42 (bit 6: HPD pin) and 0x41; if 0x41
// bit 6 says powered down (the part resets some registers when HPD
// drops, PG 4.2.1), the ADV7513 table runs again.
//
// Any byte not acknowledged sets `err` (sticky until reset); the sequence
// goes on, and a failing ADV7513 table is retried on the next check.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module av_init #(
    parameter CLK_HZ = 50_000_000,
    parameter I2C_HZ = 100_000,
    parameter MS     = CLK_HZ / 1000    // clocks per millisecond (simulation shortens it)
) (
    input  wire       clk,
    input  wire       rst,

    output wire       scl_o,
    output wire       sda_o,
    input  wire       scl_i,
    input  wire       sda_i,

    output reg        adv_ok,       // ADV7513 table written, all bytes acknowledged
    output reg        codec_ok,     // SSM2603 table written, all bytes acknowledged
    output reg  [7:0] adv_rev,      // ADV7513 register 0x00
    output reg        hpd,          // ADV7513 0x42 bit 6
    output reg        err           // a byte was not acknowledged
);
    localparam [6:0] ADV = 7'h39, CODEC = 7'h1A;

    // Table entries: {op, dev, b1, b2}
    localparam [1:0] T_WR = 2'd0, T_RD = 2'd1, T_WAIT = 2'd2, T_MARK = 2'd3;
    // T_WAIT: b1:b2 milliseconds. T_MARK: b2 says which point was reached.
    localparam [7:0] M_ADV_DONE = 8'd1, M_CODEC_DONE = 8'd2, M_LOOP = 8'd3;

    localparam [5:0] ADV_START = 6'd1, MON_START = 6'd42;

    reg [5:0] step;
    reg [24:0] entry;
    always @(*) begin
        case (step)
            6'd0:  entry = {T_WAIT, 7'd0, 8'd0,  8'd200};   // ADV7513: 200 ms after power-up (PG 4.1)
            // ADV7513
            6'd1:  entry = {T_WR, ADV, 8'hD6, 8'hC0};
            6'd2:  entry = {T_WR, ADV, 8'h41, 8'h10};
            6'd3:  entry = {T_WR, ADV, 8'h98, 8'h03};
            6'd4:  entry = {T_WR, ADV, 8'h9A, 8'hE0};
            6'd5:  entry = {T_WR, ADV, 8'h9C, 8'h30};
            6'd6:  entry = {T_WR, ADV, 8'h9D, 8'h61};
            6'd7:  entry = {T_WR, ADV, 8'hA2, 8'hA4};
            6'd8:  entry = {T_WR, ADV, 8'hA3, 8'hA4};
            6'd9:  entry = {T_WR, ADV, 8'hE0, 8'hD0};
            6'd10: entry = {T_WR, ADV, 8'hF9, 8'h00};
            6'd11: entry = {T_WR, ADV, 8'h15, 8'h20};
            6'd12: entry = {T_WR, ADV, 8'h16, 8'h30};
            6'd13: entry = {T_WR, ADV, 8'h17, 8'h02};
            6'd14: entry = {T_WR, ADV, 8'hAF, 8'h16};
            6'd15: entry = {T_WR, ADV, 8'h55, 8'h00};
            6'd16: entry = {T_WR, ADV, 8'h56, 8'h28};
            6'd17: entry = {T_WR, ADV, 8'h01, 8'h00};
            6'd18: entry = {T_WR, ADV, 8'h02, 8'h18};
            6'd19: entry = {T_WR, ADV, 8'h03, 8'h00};
            6'd20: entry = {T_WR, ADV, 8'h0A, 8'h01};
            6'd21: entry = {T_WR, ADV, 8'h0B, 8'h0E};
            6'd22: entry = {T_WR, ADV, 8'h0C, 8'h84};
            6'd23: entry = {T_WR, ADV, 8'h14, 8'h02};
            6'd24: entry = {T_WR, ADV, 8'h73, 8'h01};
            6'd25: entry = {T_RD, ADV, 8'h00, 8'h00};
            6'd26: entry = {T_MARK, 7'd0, 8'd0, M_ADV_DONE};
            // SSM2603
            6'd27: entry = {T_WR, CODEC, 8'h1E, 8'h00};          // R15 reset
            6'd28: entry = {T_WR, CODEC, 8'h0C, 8'h72};          // R6
            6'd29: entry = {T_WR, CODEC, 8'h01, 8'h17};          // R0 (LRINBOTH)
            6'd30: entry = {T_WR, CODEC, 8'h08, 8'h12};          // R4
            6'd31: entry = {T_WR, CODEC, 8'h0A, 8'h00};          // R5
            6'd32: entry = {T_WR, CODEC, 8'h0E, 8'h02};          // R7
            6'd33: entry = {T_WR, CODEC, 8'h10, 8'h00};          // R8
            6'd34: entry = {T_WAIT, 7'd0, 8'd0, 8'd100};
            6'd35: entry = {T_WR, CODEC, 8'h12, 8'h01};          // R9 active
            6'd36: entry = {T_WR, CODEC, 8'h0C, 8'h62};          // R6 output on
            6'd37: entry = {T_MARK, 7'd0, 8'd0, M_CODEC_DONE};
            // Watch the ADV7513
            6'd42: entry = {T_WAIT, 7'd0, 8'd0, 8'd100};
            6'd43: entry = {T_RD, ADV, 8'h42, 8'h00};
            6'd44: entry = {T_RD, ADV, 8'h41, 8'h00};
            6'd45: entry = {T_MARK, 7'd0, 8'd0, M_LOOP};
            default: entry = {T_MARK, 7'd0, 8'd0, M_LOOP};
        endcase
    end

    wire [1:0] e_op  = entry[24:23];
    wire [6:0] e_dev = entry[22:16];
    wire [7:0] e_b1  = entry[15:8];
    wire [7:0] e_b2  = entry[7:0];

    reg        m_start;
    wire       m_done, m_nack;
    /* verilator lint_off UNUSEDSIGNAL */
    wire       m_busy;              // the sequencer waits for done instead
    /* verilator lint_on UNUSEDSIGNAL */
    wire [7:0] m_rdata;

    i2c_master #(.CLK_HZ(CLK_HZ), .I2C_HZ(I2C_HZ)) u_i2c (
        .clk(clk), .rst(rst),
        .start(m_start), .rd(e_op == T_RD), .dev(e_dev), .b1(e_b1), .b2(e_b2),
        .busy(m_busy), .done(m_done), .nack(m_nack), .rdata(m_rdata),
        .scl_o(scl_o), .sda_o(sda_o), .scl_i(scl_i), .sda_i(sda_i)
    );

    reg [1:0]  st;                  // 0 issue, 1 wait for the I2C, 2 wait time
    reg [31:0] wcnt;
    reg        pass_ok;             // no NACK since the table started
    reg        codec_done;          // the codec table has run once

    always @(posedge clk) begin
        m_start <= 1'b0;
        if (rst) begin
            step       <= 6'd0;
            st         <= 2'd0;
            wcnt       <= 32'd0;
            adv_ok     <= 1'b0;
            codec_ok   <= 1'b0;
            adv_rev    <= 8'h00;
            hpd        <= 1'b0;
            err        <= 1'b0;
            pass_ok    <= 1'b1;
            codec_done <= 1'b0;
        end else begin
            case (st)
                2'd0: begin
                    case (e_op)
                        T_WR, T_RD: begin
                            m_start <= 1'b1;
                            st <= 2'd1;
                        end
                        T_WAIT: begin
                            wcnt <= {e_b1, e_b2} * MS;
                            st <= 2'd2;
                        end
                        default: begin      // T_MARK
                            case (e_b2)
                                M_ADV_DONE: begin
                                    adv_ok  <= pass_ok;
                                    pass_ok <= 1'b1;
                                    step    <= codec_done ? MON_START : step + 1'd1;
                                end
                                M_CODEC_DONE: begin
                                    codec_ok   <= pass_ok;
                                    codec_done <= 1'b1;
                                    step       <= MON_START;
                                end
                                default: begin   // M_LOOP: the watch passed
                                    step <= MON_START;
                                end
                            endcase
                        end
                    endcase
                end
                2'd1: begin
                    if (m_done) begin
                        st <= 2'd0;
                        if (m_nack) begin
                            err     <= 1'b1;
                            pass_ok <= 1'b0;
                            if (e_dev == ADV) adv_ok <= 1'b0;
                        end
                        if (e_op == T_RD && !m_nack) begin
                            if (e_b1 == 8'h00) adv_rev <= m_rdata;
                            if (e_b1 == 8'h42) hpd <= m_rdata[6];
                        end
                        // 0x41 bit 6 = powered down, or the read failed: set up again
                        if (e_op == T_RD && e_b1 == 8'h41 && (m_nack || m_rdata[6])) begin
                            adv_ok  <= 1'b0;
                            pass_ok <= 1'b1;
                            step    <= ADV_START;
                        end else begin
                            step <= step + 1'd1;
                        end
                    end
                end
                default: begin
                    if (wcnt == 32'd0) begin
                        st   <= 2'd0;
                        step <= step + 1'd1;
                    end else begin
                        wcnt <= wcnt - 1'd1;
                    end
                end
            endcase
        end
    end
endmodule
