// The console behind the cartridge slot: the core (core_wrap), the virtual
// cartridge's SRAM controller (vcart_sram) and milestone 2's boot loader.
// The SRAM is outside: the board's chip (c5g_top), or the C++ model of
// sim/core.
`timescale 1ns / 1ps
module console #(
	parameter ROM_HEX   = "out/rom.hex",
	parameter ROM_BYTES = 32768
) (
	input  logic        clk_sys,
	input  logic        clk_vid,
	input  logic        reset,
	input  logic [18:0] rom_size,
	input  logic [15:0] cart_flags,
	input  logic  [7:0] cart_mapper,
	input  logic  [7:0] cart_save,
	input  logic  [7:0] cart_xm,
	input  logic [31:0] cart_size,
	input  logic        math_en,
	input  logic        tia_mode,
	input  logic  [5:0] joya, joyb,
	input  logic        sw_reset, sw_select, sw_pause, sw_ldiff, sw_rdiff,
	output logic  [7:0] red, green, blue, pix_index,
	output logic        hsync, vsync, hblank, vblank, ce_pix, tia_en,
	output logic [15:0] audio_l, audio_r,
	output logic        loaded,
	output logic [17:0] SRAM_A,
	input  logic [15:0] SRAM_D_in,
	output logic [15:0] SRAM_D_out,
	output logic        SRAM_D_oe, SRAM_CE_n, SRAM_OE_n, SRAM_WE_n, SRAM_LB_n, SRAM_UB_n
);
	logic [24:0] cart_addr;
	logic        cart_read;
	logic  [7:0] cart_data, cartram_wrdata, cartram_data;
	logic [17:0] cartram_addr;
	logic        cartram_wr, cartram_rd;
	logic        ld_we, ld_ack;
	logic [18:0] ld_addr;
	logic  [7:0] ld_data;

	boot_loader #(.ROM_HEX(ROM_HEX), .ROM_BYTES(ROM_BYTES)) loader (
		.clk(clk_vid), .rst(reset), .rom_size,
		.ld_we, .ld_addr, .ld_data, .ld_ack, .done(loaded));

	vcart_sram vcart (
		.clk_sys, .clk_vid,
		.cart_addr, .cart_data,
		.cartram_addr, .cartram_wr, .cartram_rd, .cartram_wrdata, .cartram_data,
		.loading(~loaded), .ld_we, .ld_addr, .ld_data, .ld_ack,
		.SRAM_A, .SRAM_D_in, .SRAM_D_out, .SRAM_D_oe,
		.SRAM_CE_n, .SRAM_OE_n, .SRAM_WE_n, .SRAM_LB_n, .SRAM_UB_n);

	core_wrap core (
		.clk_sys, .clk_vid, .reset(reset | ~loaded),
		.cart_flags, .cart_mapper, .cart_save, .cart_xm, .cart_size, .math_en, .tia_mode,
		.cart_addr, .cart_read, .cart_data,
		.cartram_addr, .cartram_wr, .cartram_rd, .cartram_wrdata, .cartram_data,
		.joya, .joyb, .sw_reset, .sw_select, .sw_pause, .sw_ldiff, .sw_rdiff,
		.red, .green, .blue, .pix_index, .hsync, .vsync, .hblank, .vblank, .ce_pix, .tia_en,
		.audio_l, .audio_r);
endmodule
