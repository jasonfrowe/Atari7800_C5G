// The MiSTer Atari 7800 core (rtl/core, branch c5g) with the settings this
// console uses. Built with NO_ARM_MAPPER and EXTERNAL_CARTRAM: the ROM and
// the cart RAM are outside (vcart_sram on the board, C++ in sim/core), each
// answering one clk_sys after the address, as the core's block RAMs do.
//
// Settings as the MiSTer wrapper (Atari7800.sv) sets them by default, with
// the BIOS bypassed: NTSC, "warm" palette, border hidden (320 pixels a line), no overscan,
// no blend, joysticks on both ports. The High Score Cart and the SaveKey as
// the wrapper does them (hsc_en, EEPROM_24LC0X), their RAM outside
// (menu_cart's save RAM, bk_*): the HSC's 2K at $1000-$17FF of it (the
// CPU's address bits 14-0), the SaveKey's 32K all of it. The SaveKey is on
// the right port (RIOT port A bits 3 SCL, 2 SDA), where it replaces the
// joystick's down.
`timescale 1ns / 1ps
module core_wrap #(
	// stereo blend: eighths of each channel that go to the other side. The
	// core pans dual-POKEY carts hard (POKEY 1 right, POKEY 2 left); 2 gives
	// 75/25. 0 = the core's hard panning, 4 = mono. Sound that is the same on
	// both sides (TIA, a single POKEY) is unchanged by any setting.
	parameter int STEREO_MIX = 2
) (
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
	input  logic        hsc_en,     // a High Score Cart at $1000-$17FF / $3000-$3FFF
	input  logic        sk_en,      // a SaveKey in the right port

	// save RAM (32K, 1 clk latency)
	output logic [14:0] bk_addr,
	output logic        bk_we,
	output logic  [7:0] bk_wdata,
	input  logic  [7:0] bk_q,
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
	input  logic  [7:0] ext_rdata
);
	logic [7:0] PAout, PBout, PBin, PAin;
	logic [15:0] core_l, core_r;
	logic        sk_sda, sk_write;
	logic  [7:0] sk_wdata;
	logic [14:0] sk_addr;
	/* verilator lint_off UNUSEDSIGNAL */
	logic        sk_read;
	/* verilator lint_on UNUSEDSIGNAL */
	logic [3:0] idump;
	logic [1:0] ilatch;
	/* verilator lint_off UNUSEDSIGNAL */
	logic [3:0] iout, i_read;
	logic       tia_f1, tia_pal, tia_hsync, comp_tog, comp_maria, VBlank_orig;
	logic       cpu_ce, hsc_ram_cs, PAread, mapper_load_wait, mapper_init_busy;
	logic       RW;
	logic [15:0] AB;
	logic [7:0] dout, cart_din;
	logic signed [23:0] comp;
	logic       fa2_nvram_request, fa2_nvram_write, fa2_nvram_dirty;
	logic [7:0] fa2_nvram_addr, fa2_nvram_wdata;
	logic       ddram_clk, ddram_rd, ddram_we;
	logic [28:0] ddram_addr;
	logic [7:0] ddram_burstcnt, ddram_be;
	logic [63:0] ddram_din;
	/* verilator lint_on UNUSEDSIGNAL */

	// RIOT port B as the wrapper drives it (switches active low)
	assign PBin[7] = ~sw_rdiff;
	assign PBin[6] = ~sw_ldiff;
	assign PBin[5] = PBout[5];
	assign PBin[4] = PBout[4];
	assign PBin[3] = ~sw_pause;
	assign PBin[2] = PBout[2];
	assign PBin[1] = ~sw_select;
	assign PBin[0] = ~sw_reset;
	assign PAin[7:4] = {~joya[0], ~joya[1], ~joya[2], ~joya[3]};
	assign PAin[3]   = ~joyb[0];
	assign PAin[2]   = sk_en ? sk_sda : ~joyb[1];
	assign PAin[1:0] = {~joyb[2], ~joyb[3]};

	// SaveKey (24LC256) and the save RAM's port, as Atari7800.sv
	EEPROM_24LC0X #(.ADDR_WIDTH(15), .PAGE_WIDTH(6)) savekey (
		.clk(clk_sys), .ce(1'b1), .reset(reset || !sk_en),
		.SCL(PAout[3]), .SDA_in(PAout[2]), .SDA_out(sk_sda),
		.E_id(3'd0), .WC_n(1'b0),
		.data_from_ram(bk_q), .data_to_ram(sk_wdata), .ram_addr(sk_addr),
		.ram_read(sk_read), .ram_write(sk_write), .ram_done(1'b1));
	assign bk_addr  = sk_en ? sk_addr  : AB[14:0];
	assign bk_wdata = sk_en ? sk_wdata : dout;
	assign bk_we    = sk_en ? sk_write : (~RW & hsc_ram_cs);
	// 7800 mode: each button on its paddle line, either one on the fire
	// latch -- except in two-button mode (the game drives RIOT port B bit 2,
	// bit 4 for player 2, low), where pin 6 is pulled up strongly and the
	// latch never sees a press. As the MiSTer wrapper (Atari7800.sv,
	// joya_b2 / joyb_b2).
	wire joya_b2 = ~PBout[2] && ~tia_en;
	wire joyb_b2 = ~PBout[4] && ~tia_en;
	assign idump  = tia_en ? {~joyb[5], 1'b0, ~joya[5], 1'b0} : {joyb[4], joyb[5], joya[4], joya[5]};
	assign ilatch[0] = joya_b2 ? 1'b1 : (tia_en ? ~joya[4] : ~(joya[4] || joya[5]));
	assign ilatch[1] = joyb_b2 ? 1'b1 : (tia_en ? ~joyb[4] : ~(joyb[4] || joyb[5]));

	Atari7800 main (
		.clk_sys, .reset, .pause(1'b0),
		.RED(red), .GREEN(green), .BLUE(blue), .HSync(hsync), .VSync(vsync),
		.HBlank(hblank), .VBlank(vblank), .VBlank_orig, .ce_pix,
		.PAL(1'b0), .pal_temp(2'd0),
		.hsc_en(hsc_en && !sk_en), .hsc_ram_cs, .hsc_ram_dout(bk_q),
		.dout, .cpu_ce,
		.AUDIO_R(core_r), .AUDIO_L(core_l),
		.show_border(1'b0), .show_overscan(1'b0),
		.bypass_bios(1'b1), .cart_present(1'b1), .tia_mode, .cpu_driver(1'b1),
		.cart_xm, .math_en, .clk_vid,
		.cart_read, .cart_out(cart_data), .bios_out(8'h00), .AB,
		.cart_addr_out(cart_addr), .cart_flags, .cart_mapper, .cart_save, .cart_size,
		.cart_din, .RW, .loading,
		.cartram_addr, .cartram_wr, .cartram_rd, .cartram_wrdata, .cartram_data,
		.clk_arm(clk_vid), .arm_reset(reset),
		.mapper_load_start(1'b0), .mapper_load_addr(25'd0), .mapper_load_valid(1'b0),
		.mapper_load_data(8'h00), .mapper_load_end(1'b0), .mapper_load_wait, .mapper_init_busy,
		.fa2_nvram_request, .fa2_nvram_write, .fa2_nvram_addr, .fa2_nvram_wdata,
		.fa2_nvram_rdata(8'h00), .fa2_nvram_ready(1'b0), .fa2_nvram_dirty,
		.ddram_clk, .ddram_addr, .ddram_burstcnt, .ddram_busy(1'b0), .ddram_dout(64'd0),
		.ddram_dout_ready(1'b0), .ddram_rd, .ddram_din, .ddram_be, .ddram_we,
		.idump, .i_out(iout), .ilatch, .tia_stab(1'b0), .tia_f1, .tia_pal, .tia_en,
		.PAin, .PBin, .PAout, .PBout, .PAread,
		.force_bs, .mapper_revision, .cdf_ldx(1'b0), .cdf_ldy(1'b0),
		.cdf_fetch_offset_enable(1'b0), .cdf_fetch_offset(8'd0), .cdfj_entry(32'd0),
		.cdfj_stack(32'd0), .arm_audio_size_addr(16'd0),
		.sc, .clearval(8'h00), .random(8'h00), .tape_in(2'b00), .fix_sc_cs(1'b0),
		.tia_hsync, .comp, .comp_tog, .comp_maria,
		.use_stereo(1'b0), .ps2_key(11'd0), .pokey_irq(1'b0),
		.minnie_en(1'b0), .minnie_alt(1'b0), .decomb(1'b0), .mapper(6'd0),
		.pal_load(1'b0), .pal_addr(10'd0), .pal_wr(1'b0), .pal_data(8'h00),
		.blend(1'b0), .i_read, .pix_index,
		.ext_en, .ext_wr, .ext_rd, .ext_addr, .ext_wdata, .ext_rdata
	);

	// the stereo blend (unsigned samples, as the core gives them)
	wire [19:0] mix_l = (20'(8 - STEREO_MIX) * core_l) + (20'(STEREO_MIX) * core_r);
	wire [19:0] mix_r = (20'(8 - STEREO_MIX) * core_r) + (20'(STEREO_MIX) * core_l);
	// registered: the core's audio is a long chain of adders after its reset
	// (and the line-out filter follows), so the blend gets its own clock
	always_ff @(posedge clk_sys) begin
		audio_l <= mix_l[18:3];
		audio_r <= mix_r[18:3];
	end
endmodule
