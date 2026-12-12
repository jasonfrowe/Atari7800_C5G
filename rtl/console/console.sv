// The console behind the cartridge slot: the core (core_wrap) and the
// virtual cartridge -- the menu cartridge it boots into (menu_cart: menu
// ROM/RAM in block RAM, SD card, loader) and the game's memory in the SRAM
// (vcart_sram). The SRAM is outside: the board's chip (c5g_top), or the C++
// model of sim/core.
`timescale 1ns / 1ps
module console #(
	parameter MENU_HEX = "menu.hex",
	parameter FREQ     = 14_318_182,
	parameter SAVE_IDLE = FREQ / 2
) (
	input  logic        clk_sys,
	input  logic        clk_vid,
	input  logic        reset,      // reset button or power-up: back to the menu
	input  logic        reset_pwr,  // power-up only (the SD card and the saves' write-back)
	output logic  [2:0] save_led,   // 0 armed, 1 a save waiting or being written, 2 a write failed
	input  logic  [5:0] joya, joyb,
	input  logic        sw_reset, sw_select, sw_pause, sw_ldiff, sw_rdiff,
	output logic  [7:0] red, green, blue, pix_index,
	output logic        hsync, vsync, hblank, vblank, ce_pix, tia_en,
	output logic [15:0] audio_l, audio_r,
	output logic        menu_mode,
	output logic        core_held,  // the core is held in reset (power-up, launch, waiting for the buttons)
	// the game's cart settings (for the bench and the LEDs)
	output logic [15:0] g_flags,
	output logic  [7:0] g_mapper, g_save, g_xm,
	output logic [31:0] g_size,
	output logic        g_math,
	output logic        g_tia,
	output logic [17:0] SRAM_A,
	input  logic [15:0] SRAM_D_in,
	output logic [15:0] SRAM_D_out,
	output logic        SRAM_D_oe, SRAM_CE_n, SRAM_OE_n, SRAM_WE_n, SRAM_LB_n, SRAM_UB_n,
	output logic        sd_cs, sd_sck, sd_mosi,
	input  logic        sd_miso
);
	logic [24:0] cart_addr;
	logic        cart_read;
	logic  [7:0] cart_data, cartram_wrdata, cartram_data;
	logic  [7:0] g_cart_data, g_cartram_data, m_cart_data, m_cartram_data;
	logic [17:0] cartram_addr;
	logic        cartram_wr, cartram_rd;
	logic        ld_we, core_reset;
	logic [18:0] ld_addr;
	logic  [7:0] ld_data;
	logic        ext_wr, ext_rd;
	logic        det_start, det_valid, det_end;
	logic [31:0] det_size;
	logic [18:0] det_addr;
	logic  [7:0] det_data;
	logic  [5:0] force_bs;
	logic        sc;
	logic  [2:0] mapper_revision;
	/* verilator lint_off UNUSEDSIGNAL */
	logic        cdf_ldx, cdf_ldy, cdf_fetch_offset_enable;
	logic  [7:0] cdf_fetch_offset;
	logic [31:0] cdfj_entry, cdfj_stack;
	logic [15:0] arm_audio_size_addr;
	/* verilator lint_on UNUSEDSIGNAL */
	logic  [3:0] ext_addr;
	logic  [7:0] ext_wdata, ext_rdata;
	logic [14:0] bk_addr;
	logic        bk_we;
	logic  [7:0] bk_wdata, bk_q;
	logic [18:0] ram_base;
	logic [16:0] ram_mask;
	logic        ram_en, ram_bram;
	// The game's save device (header byte 58: bit 0 High Score Cart, bit 1
	// SaveKey; an XM, byte 63 bit 0, has an HSC): the HSC when it may have
	// one, else the SaveKey (it takes the right port's joystick down).
	wire g_hsc = !menu_mode && (g_save[0] || g_xm[0]);
	wire g_sk  = !menu_mode && g_save[1] && !g_save[0] && !g_xm[0];

	menu_cart #(.MENU_HEX(MENU_HEX), .FREQ(FREQ), .SAVE_IDLE(SAVE_IDLE)) menu (
		.clk(clk_sys), .rst(reset), .rst_pwr(reset_pwr), .btn_held(joya[4] | joya[5] | joyb[4] | joyb[5]),
		.menu_mode, .core_reset,
		.cart_addr, .cart_data(m_cart_data),
		.cartram_addr, .cartram_wr, .cartram_wrdata, .cartram_data(m_cartram_data),
		.bk_addr, .bk_we, .bk_wdata, .bk_q, .ram_base, .ram_mask, .ram_en, .ram_bram, .save_led,
		.ext_wr, .ext_addr, .ext_wdata, .ext_rdata,
		.g_flags, .g_mapper, .g_save, .g_xm, .g_size, .g_math, .g_tia,
		.det_start, .det_valid, .det_addr, .det_data, .det_end, .det_size,
		.ld_we, .ld_addr, .ld_data,
		.sd_cs, .sd_sck, .sd_mosi, .sd_miso);

	vcart_sram vcart (
		.clk_sys, .clk_vid,
		.cart_addr, .cart_data(g_cart_data),
		.cartram_addr, .cartram_wr(cartram_wr & ~menu_mode), .cartram_rd(cartram_rd & ~menu_mode),
		.cartram_wrdata, .cartram_data(g_cartram_data),
		.ram_base, .ram_mask, .ram_en,
		.loading(menu_mode), .ld_we, .ld_addr, .ld_data,
		.SRAM_A, .SRAM_D_in, .SRAM_D_out, .SRAM_D_oe,
		.SRAM_CE_n, .SRAM_OE_n, .SRAM_WE_n, .SRAM_LB_n, .SRAM_UB_n);

	// the 2600 bank-switch detector, fed the bytes as they are loaded (as the
	// MiSTer wrapper feeds it the download)
	detect2600 detect (
		.clk(clk_sys), .load_start(det_start), .load_addr({6'd0, det_addr}), .load_valid(det_valid),
		.load_end(det_end), .cart_size(det_size), .data(det_data),
		.force_bs, .sc, .mapper_revision, .cdf_ldx, .cdf_ldy, .cdf_fetch_offset_enable,
		.cdf_fetch_offset, .cdfj_entry, .cdfj_stack, .arm_audio_size_addr);

	assign core_held    = core_reset;
	assign cart_data    = menu_mode ? m_cart_data    : g_cart_data;
	assign cartram_data = (menu_mode || ram_bram) ? m_cartram_data : g_cartram_data;

	// The menu: a 32K linear cart with 16K of RAM at $4000 (flags bit 2)
	core_wrap core (
		.clk_sys, .clk_vid, .reset(reset | core_reset), .loading(core_reset),
		.cart_flags (menu_mode ? 16'h0004 : g_flags),
		.cart_mapper(menu_mode ? 8'h00 : g_mapper),
		.cart_save  (menu_mode ? 8'h00 : g_save),
		.cart_xm    (menu_mode ? 8'h00 : g_xm),
		.cart_size  (menu_mode ? 32'd32768 : g_size),
		.math_en    (menu_mode ? 1'b0 : g_math),
		.tia_mode   (menu_mode ? 1'b0 : g_tia),
		.hsc_en(g_hsc), .sk_en(g_sk), .bk_addr, .bk_we, .bk_wdata, .bk_q,
		.force_bs, .sc, .mapper_revision,
		.cart_addr, .cart_read, .cart_data,
		.cartram_addr, .cartram_wr, .cartram_rd, .cartram_wrdata, .cartram_data,
		.joya, .joyb, .sw_reset, .sw_select, .sw_pause, .sw_ldiff, .sw_rdiff,
		.red, .green, .blue, .pix_index, .hsync, .vsync, .hblank, .vblank, .ce_pix, .tia_en,
		.audio_l, .audio_r,
		.ext_en(menu_mode), .ext_wr, .ext_rd, .ext_addr, .ext_wdata, .ext_rdata);
endmodule
