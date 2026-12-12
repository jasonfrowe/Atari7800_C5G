// core_wrap with the frame buffer on its video output and the 720p side
// running on its own clock: what the HDMI connector would get, for tb_hdmi.
`timescale 1ns / 1ps
module av_sim (

	input  logic        clk_sys,    // 14.318 MHz
	input  logic        clk_vid,    // 57.27 MHz, 4 x clk_sys, rising edges aligned
	input  logic        reset,
	input  logic        loading,    // clears the console's RAM (as the MiSTer wrapper does on a download)

	// cartridge header fields (Atari7800.sv names)
	input  logic [15:0] cart_flags,
	input  logic  [7:0] cart_mapper,
	input  logic  [7:0] cart_save,
	input  logic  [7:0] cart_xm,
	input  logic [31:0] cart_size,
	input  logic        math_en,
	input  logic        tia_mode,
	// 2600 bank switching, from detect2600 (console.sv)
	input  logic  [5:0] force_bs,
	input  logic        sc,
	input  logic  [2:0] mapper_revision,

	// ROM
	output logic [24:0] cart_addr,
	output logic        cart_read,
	input  logic  [7:0] cart_data,

	// cart RAM
	output logic [17:0] cartram_addr,
	output logic        cartram_wr,
	output logic        cartram_rd,
	output logic  [7:0] cartram_wrdata,
	input  logic  [7:0] cartram_data,

	// controls (MiSTer joystick bits: 0 R, 1 L, 2 D, 3 U, 4 fire 1, 5 fire 2;
	// active high) and console switches (active high)
	input  logic  [5:0] joya,
	input  logic  [5:0] joyb,
	input  logic        sw_reset,
	input  logic        sw_select,
	input  logic        sw_pause,
	input  logic        sw_ldiff,   // 1 = A (pro)
	input  logic        sw_rdiff,

	// video and audio
	output logic  [7:0] red,
	output logic  [7:0] green,
	output logic  [7:0] blue,
	output logic  [7:0] pix_index,
	output logic        hsync,
	output logic        vsync,
	output logic        hblank,
	output logic        vblank,
	output logic        ce_pix,
	output logic        tia_en,
	output logic [15:0] audio_l,
	output logic [15:0] audio_r,

	// register window $0460-$046F (the menu's registers)
	input  logic        ext_en,
	output logic        ext_wr,
	output logic        ext_rd,
	output logic  [3:0] ext_addr,
	output logic  [7:0] ext_wdata,
	input  logic  [7:0] ext_rdata,
	input  logic        clk_video,
	input  logic        rst_video,
	output logic [23:0] hd_rgb,
	output logic        hd_de, hd_hs, hd_vs
);
	core_wrap core (.clk_sys, .clk_vid, .reset, .loading, .cart_flags, .cart_mapper, .cart_save, .cart_xm, .cart_size, .math_en, .tia_mode, .force_bs, .sc, .mapper_revision, .cart_addr, .cart_read, .cart_data, .cartram_addr, .cartram_wr, .cartram_rd, .cartram_wrdata, .cartram_data, .joya, .joyb, .sw_reset, .sw_select, .sw_pause, .sw_ldiff, .sw_rdiff, .red, .green, .blue, .pix_index, .hsync, .vsync, .hblank, .vblank, .ce_pix, .tia_en, .audio_l, .audio_r, .ext_en, .ext_wr, .ext_rd, .ext_addr, .ext_wdata, .ext_rdata);
	framebuffer #(.PALETTE("rtl/palettes/NWARM.hex")) fb (
		.clk_sys, .ce_pix, .hblank, .vblank, .pix_index, .tia(tia_en),
		.clk_video, .rst_video, .rgb(hd_rgb), .de(hd_de), .hs(hd_hs), .vs(hd_vs));
endmodule
