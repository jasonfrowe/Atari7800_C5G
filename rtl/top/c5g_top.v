// ============================================================================
// c5g_top -- the Atari 7800 on the Terasic C5G (milestone 3).
//
//   Core : the MiSTer core (rtl/core) behind the virtual cartridge
//          (rtl/console). It boots into the AstroCart menu (menu/menu.bin,
//          built into the bitstream as quartus/menu.hex), which browses the
//          micro SD card (FAT32) and loads the chosen .a78 into the SRAM;
//          the game then starts from its header's settings, BIOS bypassed.
//   HDMI : the core's picture through a 320x240 frame buffer at 1280x720p60.
//   Audio: the core's sound at 48 kHz, I2S to the codec (line out) and to
//          the ADV7513 (three wires from LEDG5-7, DECISIONS.md D7).
//   I2C  : av_init sets up both chips, then watches the ADV7513.
//
// Controls (board, for now)
//   KEY0 Reset   KEY1 Pause   KEY2 button 2   KEY3 button 1 (joystick 1)
//   SW0 right  SW1 left  SW2 down  SW3 up  (joystick 1)
//   SW5 Select (flip up and back down)
//   SW8 right difficulty, SW9 left difficulty (up = A / pro)
//   SW6 up: 4:3 picture (960x720 with side bars) instead of 16:9 (full width)
//   SW7 up: milestone 1's test pattern and 1 kHz tone instead of the core
//
// LEDs (lit = on)
//   LEDR0 a game is running (off: the menu)   LEDR1 core PLL locked
//   LEDR2 the core is in 2600 mode   LEDR3 saves armed (a save file was
//   loaded)   LEDR4 a save is waiting or being written
//   LEDR5 a save write failed   LEDR8 HPD   LEDR9 I2C error (sticky)
//   LEDG0 heartbeat  LEDG1 video PLL  LEDG2 audio PLL  LEDG3 ADV7513 set up
//   LEDG4 codec set up   LEDG5-7 I2S lines (dark on our board: RN33 removed
//   for the HDMI audio wires)
//
// Reset: CPU_RESET_n (KEY4) restarts everything: back to the menu -- except
// the core PLL and the saves' write-back (rst_cp: PLL lock only), so a High
// Score Cart / SaveKey save the game has just made still reaches the card.
// HEX0/HEX1 are driven off; HEX2/HEX3 are GPIO pins, left alone.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module c5g_top (
    input  wire        CLOCK_50_B5B,   // system, video PLL
    input  wire        CLOCK_50_B6A,   // audio PLL
    input  wire        CLOCK_50_B7A,   // core PLL (one clock pin per PLL)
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
    input  wire        AUD_ADCDAT,

    output wire [17:0] SRAM_A,
    inout  wire [15:0] SRAM_D,
    output wire        SRAM_CE_n,
    output wire        SRAM_OE_n,
    output wire        SRAM_WE_n,
    output wire        SRAM_LB_n,
    output wire        SRAM_UB_n,

    // micro SD card, SPI mode: DAT3 = CS, CMD = MOSI, DAT0 = MISO
    output wire        SD_CLK,
    output wire        SD_CMD,
    input  wire        SD_DAT0,
    output wire        SD_DAT3
);
    wire clk50 = CLOCK_50_B5B;

    // ---- reset (50 MHz domain) ----------------------------------------------
    reg [2:0] rst_sync = 3'b111;
    always @(posedge clk50) rst_sync <= {rst_sync[1:0], ~CPU_RESET_n};
    wire rst50 = rst_sync[2];

    // ---- PLLs ---------------------------------------------------------------
    wire clk_video, clk_audio, clk_sys, clk_vid;
    wire locked_v, locked_a, locked_c;

    pll_one #(.OUT_FREQ("74.250000 MHz")) u_pll_video (
        .refclk(clk50), .rst(~CPU_RESET_n), .outclk(clk_video), .locked(locked_v));
    pll_one #(.OUT_FREQ("12.288000 MHz")) u_pll_audio (
        .refclk(CLOCK_50_B6A), .rst(~CPU_RESET_n), .outclk(clk_audio), .locked(locked_a));
    pll_core u_pll_core (
        .refclk(CLOCK_50_B7A), .rst(1'b0), .clk_sys(clk_sys), .clk_vid(clk_vid), .locked(locked_c));

    reg [2:0] rst_v_sync = 3'b111, rst_a_sync = 3'b111, rst_c_sync = 3'b111, rst_cp_sync = 3'b111;
    always @(posedge clk_video) rst_v_sync <= {rst_v_sync[1:0], ~locked_v | rst50};
    always @(posedge clk_audio) rst_a_sync <= {rst_a_sync[1:0], ~locked_a | rst50};
    always @(posedge clk_vid)   rst_c_sync <= {rst_c_sync[1:0], ~locked_c | rst50};
    always @(posedge clk_vid)   rst_cp_sync <= {rst_cp_sync[1:0], ~locked_c};
    wire rst_v = rst_v_sync[2];
    wire rst_a = rst_a_sync[2];
    wire rst_c = rst_c_sync[2];     // clk_vid domain; the core samples it on clk_sys (same PLL)
    wire rst_cp = rst_cp_sync[2];   // the same without the button

    // ---- controls (clk_sys) -------------------------------------------------
    reg [9:0] sw_s1, sw_s;
    reg [3:0] key_s1, key_s;
    always @(posedge clk_sys) begin
        sw_s1 <= SW;   sw_s <= sw_s1;
        key_s1 <= KEY; key_s <= key_s1;
    end
    wire [5:0] joya = {~key_s[2], ~key_s[3], sw_s[3], sw_s[2], sw_s[1], sw_s[0]};   // B2 B1 U D L R

    // ---- the console --------------------------------------------------------
    wire [7:0]  pix_index;
    /* verilator lint_off UNUSEDSIGNAL */
    wire [7:0]  red, green, blue;
    wire        hsync, vsync;
    /* verilator lint_on UNUSEDSIGNAL */
    wire        hblank, vblank, ce_pix, tia_en, menu_mode;
    /* verilator lint_off UNUSEDSIGNAL */
    wire [15:0] g_flags;
    wire [7:0]  g_mapper, g_save, g_xm;
    wire [31:0] g_size;
    wire        g_math;
    /* verilator lint_on UNUSEDSIGNAL */
    wire [15:0] audio_l, audio_r;
    wire [15:0] sram_d_out;
    wire        sram_d_oe;
    wire [2:0]  save_led;

    console #(.MENU_HEX("menu.hex")) u_console (
        .clk_sys(clk_sys), .clk_vid(clk_vid), .reset(rst_c), .reset_pwr(rst_cp), .save_led(save_led),
        .joya(joya), .joyb(6'd0),
        .sw_reset(~key_s[0]), .sw_select(sw_s[5]), .sw_pause(~key_s[1]),
        .sw_ldiff(sw_s[9]), .sw_rdiff(sw_s[8]),
        .red(red), .green(green), .blue(blue), .pix_index(pix_index),
        .hsync(hsync), .vsync(vsync), .hblank(hblank), .vblank(vblank), .ce_pix(ce_pix), .tia_en(tia_en),
        .audio_l(audio_l), .audio_r(audio_r),
        .menu_mode(menu_mode), .core_held(),
        .g_flags(g_flags), .g_mapper(g_mapper), .g_save(g_save), .g_xm(g_xm), .g_size(g_size), .g_math(g_math),
        .SRAM_A(SRAM_A), .SRAM_D_in(SRAM_D), .SRAM_D_out(sram_d_out), .SRAM_D_oe(sram_d_oe),
        .SRAM_CE_n(SRAM_CE_n), .SRAM_OE_n(SRAM_OE_n), .SRAM_WE_n(SRAM_WE_n),
        .SRAM_LB_n(SRAM_LB_n), .SRAM_UB_n(SRAM_UB_n),
        .sd_cs(SD_DAT3), .sd_sck(SD_CLK), .sd_mosi(SD_CMD), .sd_miso(SD_DAT0));

    assign SRAM_D = sram_d_oe ? sram_d_out : 16'hzzzz;

    // ---- video --------------------------------------------------------------
    wire [23:0] fb_rgb;
    wire        fb_de, fb_hs, fb_vs;
    framebuffer u_fb (
        .clk_sys(clk_sys), .ce_pix(ce_pix), .hblank(hblank), .vblank(vblank), .pix_index(pix_index), .tia(tia_en),
        .clk_video(clk_video), .rst_video(rst_v), .narrow(narrow_s[1]),
        .rgb(fb_rgb), .de(fb_de), .hs(fb_hs), .vs(fb_vs));

    // milestone 1's pattern, for SW7
    wire        tp_de, tp_hs, tp_vs, tp_fs;
    wire [11:0] tp_x, tp_y;
    wire [23:0] tp_rgb;
    hdmi_timing u_tp_timing (
        .clk(clk_video), .rst(rst_v),
        .de(tp_de), .hs(tp_hs), .vs(tp_vs), .x(tp_x), .y(tp_y), .frame_start(tp_fs));
    test_pattern u_pattern (
        .clk(clk_video), .rst(rst_v),
        .de(tp_de), .frame_start(tp_fs), .x(tp_x), .y(tp_y), .rgb(tp_rgb));
    reg tp_de_d, tp_hs_d, tp_vs_d;

    reg [1:0] pat_s, narrow_s;
    always @(posedge clk_video) narrow_s <= {narrow_s[0], SW[6]};
    always @(posedge clk_video) begin
        pat_s <= {pat_s[0], SW[7]};
        tp_de_d <= tp_de;  tp_hs_d <= tp_hs;  tp_vs_d <= tp_vs;
        if (pat_s[1]) begin
            HDMI_TX_D <= tp_rgb;  HDMI_TX_DE <= tp_de_d;  HDMI_TX_HS <= tp_hs_d;  HDMI_TX_VS <= tp_vs_d;
        end else begin
            HDMI_TX_D <= fb_rgb;  HDMI_TX_DE <= fb_de;    HDMI_TX_HS <= fb_hs;    HDMI_TX_VS <= fb_vs;
        end
    end

    // pixel clock out, inverted (see M1 notes in DECISIONS.md D13)
    altddio_out #(
        .extend_oe_disable("OFF"), .intended_device_family("Cyclone V"),
        .invert_output("OFF"), .lpm_hint("UNUSED"), .lpm_type("altddio_out"),
        .oe_reg("UNREGISTERED"), .power_up_high("OFF"), .width(1)
    ) u_hdmi_clk (
        .datain_h(1'b0), .datain_l(1'b1), .outclock(clk_video), .dataout(HDMI_TX_CLK),
        .aclr(1'b0), .aset(1'b0), .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0));

    // ---- audio --------------------------------------------------------------
    wire        req, sclk, lrclk, sd;
    wire [15:0] tone_s, core_l, core_r;
    reg  [1:0]  tone_sel;
    always @(posedge clk_audio) tone_sel <= {tone_sel[0], SW[7]};

    tone u_tone (.clk(clk_audio), .rst(rst_a), .step(req), .sample(tone_s));
    audio_bridge u_bridge (
        .clk_sys(clk_sys), .core_l(audio_l), .core_r(audio_r),
        .mclk(clk_audio), .rst_a(rst_a), .req(req), .left(core_l), .right(core_r));
    i2s_tx u_i2s (
        .mclk(clk_audio), .rst(rst_a),
        .left(tone_sel[1] ? tone_s : core_l), .right(tone_sel[1] ? tone_s : core_r),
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
    assign AUD_ADCLRCK = lrclk;
    assign AUD_DACDAT  = sd;

    // ---- I2C: ADV7513 and SSM2603 --------------------------------------------
    wire scl_o, sda_o;
    wire adv_ok, codec_ok, hpd, i2c_err;
    /* verilator lint_off UNUSEDSIGNAL */
    wire [7:0] adv_rev;
    /* verilator lint_on UNUSEDSIGNAL */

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

    assign LEDR = {i2c_err, hpd, 2'd0, save_led[2], save_led[1], save_led[0], tia_en, locked_c, ~menu_mode};
    assign LEDG = {sd, lrclk, sclk, codec_ok, adv_ok, locked_a, locked_v, beat[25]};
    assign HEX0 = 7'h7F;
    assign HEX1 = 7'h7F;

    wire unused = &{1'b0, HDMI_TX_INT, AUD_ADCDAT, sw_s[7:6], sw_s[4]};   // (SW6/SW7 are read in their own domains)
endmodule
