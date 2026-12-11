// ============================================================================
// c5g_top -- milestone 1: video and sound bring-up on the Terasic C5G.
//
//   HDMI : 1280x720p60 test pattern through the ADV7513 (74.25 MHz).
//   Audio: a 1 kHz tone, 48 kHz I2S, to the SSM2603 (line out) and to the
//          ADV7513 over three wires from LEDG5-7 (DECISIONS.md D7).
//          SW0 up mutes the right channel (a left/right check).
//   I2C  : av_init sets up both chips, then watches the ADV7513.
//
// LEDs (lit = on)
//   LEDR7-0  ADV7513 chip revision (register 0x00), once read
//   LEDR8    ADV7513 sees HPD (a sink is connected)
//   LEDR9    an I2C byte was not acknowledged (sticky)
//   LEDG0    heartbeat (50 MHz clock running)
//   LEDG1    video PLL locked      LEDG2  audio PLL locked
//   LEDG3    ADV7513 set up        LEDG4  codec set up
//   LEDG5-7  I2S SCLK, LRCLK, data (also wired to the ADV7513; they glow)
//
// Reset: CPU_RESET_n (KEY4) or KEY0. HEX0/HEX1 are driven off; HEX2/HEX3
// are GPIO header pins and are left alone (S1/S2 off).
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module c5g_top (
    input  wire        CLOCK_50_B5B,   // system, video PLL
    input  wire        CLOCK_50_B6A,   // audio PLL (one clock pin cannot reach both PLLs)
    input  wire        CPU_RESET_n,
    input  wire [3:0]  KEY,
    input  wire [9:0]  SW,
    output wire [9:0]  LEDR,
    output wire [7:0]  LEDG,
    output wire [6:0]  HEX0,
    output wire [6:0]  HEX1,

    output reg  [23:0] HDMI_TX_D,
    output wire        HDMI_TX_CLK,
    output reg         HDMI_TX_DE,
    output reg         HDMI_TX_HS,
    output reg         HDMI_TX_VS,
    input  wire        HDMI_TX_INT,

    inout  wire        I2C_SCL,
    inout  wire        I2C_SDA,

    output wire        AUD_XCK,
    output wire        AUD_BCLK,
    output wire        AUD_DACLRCK,
    output wire        AUD_DACDAT,
    output wire        AUD_ADCLRCK,
    input  wire        AUD_ADCDAT
);
    wire clk50 = CLOCK_50_B5B;

    // ---- reset (50 MHz domain) ----------------------------------------------
    reg [2:0] rst_sync = 3'b111;
    always @(posedge clk50) rst_sync <= {rst_sync[1:0], ~(CPU_RESET_n & KEY[0])};
    wire rst50 = rst_sync[2];

    // ---- PLLs ---------------------------------------------------------------
    wire clk_video, clk_audio, locked_v, locked_a;

    pll_one #(.OUT_FREQ("74.250000 MHz")) u_pll_video (
        .refclk(clk50), .rst(~CPU_RESET_n), .outclk(clk_video), .locked(locked_v));

    pll_one #(.OUT_FREQ("12.288000 MHz")) u_pll_audio (
        .refclk(CLOCK_50_B6A), .rst(~CPU_RESET_n), .outclk(clk_audio), .locked(locked_a));

    reg [2:0] rst_v_sync = 3'b111, rst_a_sync = 3'b111;
    always @(posedge clk_video) rst_v_sync <= {rst_v_sync[1:0], ~locked_v | rst50};
    always @(posedge clk_audio) rst_a_sync <= {rst_a_sync[1:0], ~locked_a | rst50};
    wire rst_v = rst_v_sync[2];
    wire rst_a = rst_a_sync[2];

    // ---- video --------------------------------------------------------------
    wire        de, hs, vs, fs;
    wire [11:0] x, y;
    wire [23:0] rgb;

    hdmi_timing u_timing (
        .clk(clk_video), .rst(rst_v),
        .de(de), .hs(hs), .vs(vs), .x(x), .y(y), .frame_start(fs));

    test_pattern u_pattern (
        .clk(clk_video), .rst(rst_v),
        .de(de), .frame_start(fs), .x(x), .y(y), .rgb(rgb));

    reg de_d, hs_d, vs_d;           // match the pattern's one clock
    always @(posedge clk_video) begin
        de_d <= de;  hs_d <= hs;  vs_d <= vs;
        HDMI_TX_D  <= rgb;          // output registers (FAST_OUTPUT_REGISTER in the .qsf)
        HDMI_TX_DE <= de_d;
        HDMI_TX_HS <= hs_d;
        HDMI_TX_VS <= vs_d;
    end

    // The pixel clock goes out inverted (a DDR output: low in the first
    // half, high in the second), so the ADV7513 samples in the middle of
    // each data bit: 6.7 ns either side against its 1.8 ns setup and 1.3 ns
    // hold (datasheet Table 1).
    altddio_out #(
        .extend_oe_disable("OFF"), .intended_device_family("Cyclone V"),
        .invert_output("OFF"), .lpm_hint("UNUSED"), .lpm_type("altddio_out"),
        .oe_reg("UNREGISTERED"), .power_up_high("OFF"), .width(1)
    ) u_hdmi_clk (
        .datain_h(1'b0), .datain_l(1'b1), .outclock(clk_video), .dataout(HDMI_TX_CLK),
        .aclr(1'b0), .aset(1'b0), .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0));

    // ---- audio --------------------------------------------------------------
    wire        req, sclk, lrclk, sd;
    wire [15:0] sample;
    reg  [1:0]  mute_r;
    always @(posedge clk_audio) mute_r <= {mute_r[0], SW[0]};

    tone u_tone (.clk(clk_audio), .rst(rst_a), .step(req), .sample(sample));

    i2s_tx u_i2s (
        .mclk(clk_audio), .rst(rst_a),
        .left(sample), .right(mute_r[1] ? 16'h0000 : sample),
        .req(req), .sclk(sclk), .lrclk(lrclk), .sd(sd));

    altddio_out #(
        .extend_oe_disable("OFF"), .intended_device_family("Cyclone V"),
        .invert_output("OFF"), .lpm_hint("UNUSED"), .lpm_type("altddio_out"),
        .oe_reg("UNREGISTERED"), .power_up_high("OFF"), .width(1)
    ) u_aud_xck (
        .datain_h(1'b1), .datain_l(1'b0), .outclock(clk_audio), .dataout(AUD_XCK),
        .aclr(1'b0), .aset(1'b0), .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0));

    assign AUD_BCLK    = sclk;
    assign AUD_DACLRCK = lrclk;
    assign AUD_ADCLRCK = lrclk;     // the codec is a slave both ways
    assign AUD_DACDAT  = sd;

    // ---- I2C: ADV7513 and SSM2603 --------------------------------------------
    wire scl_o, sda_o;
    wire adv_ok, codec_ok, hpd, i2c_err;
    wire [7:0] adv_rev;

    assign I2C_SCL = scl_o ? 1'bz : 1'b0;
    assign I2C_SDA = sda_o ? 1'bz : 1'b0;

    reg [1:0] scl_in, sda_in;
    always @(posedge clk50) begin
        scl_in <= {scl_in[0], I2C_SCL};
        sda_in <= {sda_in[0], I2C_SDA};
    end

    av_init u_av (
        .clk(clk50), .rst(rst50),
        .scl_o(scl_o), .sda_o(sda_o), .scl_i(scl_in[1]), .sda_i(sda_in[1]),
        .adv_ok(adv_ok), .codec_ok(codec_ok), .adv_rev(adv_rev), .hpd(hpd), .err(i2c_err));

    // ---- LEDs and displays --------------------------------------------------
    reg [25:0] beat;
    always @(posedge clk50) beat <= beat + 1'd1;

    assign LEDR = {i2c_err, hpd, adv_rev};
    assign LEDG = {sd, lrclk, sclk, codec_ok, adv_ok, locked_a, locked_v, beat[25]};
    assign HEX0 = 7'h7F;            // common anode: high = segment off
    assign HEX1 = 7'h7F;

    // Unused inputs, named so the intent is clear
    wire unused = &{1'b0, KEY[3:1], SW[9:1], HDMI_TX_INT, AUD_ADCDAT};
endmodule
