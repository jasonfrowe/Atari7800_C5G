// ============================================================================
// vcart_sram -- the virtual cartridge's memory: the core's ROM and cart RAM
// in the board's SRAM (IS61WV25616, 256K x 16, 10 ns or faster).
//
// The core expects block-RAM behaviour: data for the address it presents
// after one clk_sys edge is there before the next one. The SRAM gives one
// access per clk_sys cycle (70 ns), timed on clk_vid (4 x clk_sys, from the
// same PLL, rising edges aligned). Counting clk_vid edges after the clk_sys
// edge at which the core's outputs change (v0):
//
//   v1  address (and data and byte enables for a write) to the pins
//   v2  write: WE low
//   v3  write: WE high; read: data sampled (35 ns after the address went
//       out) into cart_data or cartram_data, ready for the core at v4
//
// What the slot does, in this order: a loader write (loading: the menu
// runs from block RAM meanwhile, see menu_cart); a cart RAM write or read (cartram_wr/rd); else a
// ROM read at cart_addr. ROM data is only refreshed on ROM slots and cart
// RAM data only on RAM reads; tb_core compares the whole console with the
// ideal one-cycle memory to show that this is invisible to the core.
//
// SRAM layout (byte addresses; SRAM_A = byte >> 1, lane = byte bit 0):
//   0x00000-         ROM, up to 512 KB
//   ram_base-0x7FFFF cart RAM: cartram_addr[16:0] & ram_mask. 128 KB at
//                    0x60000 (the core's own block-RAM version's size) for
//                    ROMs up to 384 KB; for larger ones menu_cart picks what
//                    fits above the ROM, or none (ram_en low: cart RAM
//                    writes are dropped)
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module vcart_sram (
    input  wire        clk_sys,
    input  wire        clk_vid,

    // core (clk_sys domain)
    input  wire [24:0] cart_addr,
    output reg  [7:0]  cart_data,
    input  wire [17:0] cartram_addr,
    input  wire        cartram_wr,
    input  wire        cartram_rd,
    input  wire [7:0]  cartram_wrdata,
    output reg  [7:0]  cartram_data,
    input  wire [18:0] ram_base,    // (steady while the game runs)
    input  wire [16:0] ram_mask,
    input  wire        ram_en,

    // loader (clk_sys domain, like the core): while `loading`, the slot
    // belongs to it: each clk_sys cycle with ld_we high is one write
    input  wire        loading,
    input  wire        ld_we,
    input  wire [18:0] ld_addr,     // byte address in the SRAM
    input  wire [7:0]  ld_data,

    // SRAM pins (the data bus as in/out/enable; the top level makes the
    // tri-state pin)
    output reg  [17:0] SRAM_A,
    input  wire [15:0] SRAM_D_in,
    output wire [15:0] SRAM_D_out,
    output reg         SRAM_D_oe,
    output reg         SRAM_CE_n,
    output reg         SRAM_OE_n,
    output reg         SRAM_WE_n,
    output reg         SRAM_LB_n,
    output reg         SRAM_UB_n
);
    // Find v1: a toggle on clk_sys, seen changed on clk_vid
    reg tog = 1'b0;
    always @(posedge clk_sys) tog <= ~tog;
    reg tog_v = 1'b0;
    reg [1:0] ph = 2'd0;            // 1 = v1, 2 = v2, 3 = v3, 0 = v0
    always @(posedge clk_vid) begin
        tog_v <= tog;
        ph <= (tog != tog_v) ? 2'd2 : ph + 1'd1;  // the edge that sees the change is v1
    end
    wire at_v1 = (tog != tog_v);
    wire at_v2 = (ph == 2'd2);
    wire at_v3 = (ph == 2'd3);

    reg        op_wr, op_ram;       // the slot's access
    reg        lane;                // byte address bit 0
    reg [7:0]  wdata;
    assign SRAM_D_out = {wdata, wdata};

    initial begin
        SRAM_CE_n = 1'b1; SRAM_OE_n = 1'b1; SRAM_WE_n = 1'b1;
        SRAM_LB_n = 1'b1; SRAM_UB_n = 1'b1; SRAM_D_oe = 1'b0;
    end

    always @(posedge clk_vid) begin
        if (at_v1) begin
            reg [18:0] a;
            if (loading) begin
                a      = ld_addr;
                op_wr  <= ld_we;
                op_ram <= 1'b0;
                wdata  <= ld_data;
            end else if (ram_en && (cartram_wr || cartram_rd)) begin
                a      = ram_base + {2'b00, cartram_addr[16:0] & ram_mask};
                op_wr  <= cartram_wr;
                op_ram <= 1'b1;
                wdata  <= cartram_wrdata;
            end else begin
                a      = cart_addr[18:0];
                op_wr  <= 1'b0;
                op_ram <= 1'b0;
            end
            SRAM_A    <= a[18:1];
            lane      <= a[0];
            SRAM_CE_n <= 1'b0;
            // reads enable both bytes; a write only its own
            SRAM_OE_n <= (loading ? ld_we : ram_en & cartram_wr);
            SRAM_LB_n <= (loading ? ld_we : ram_en & cartram_wr) &  a[0];
            SRAM_UB_n <= (loading ? ld_we : ram_en & cartram_wr) & ~a[0];
            SRAM_D_oe <= (loading ? ld_we : ram_en & cartram_wr);
            SRAM_WE_n <= 1'b1;
        end else if (at_v2) begin
            SRAM_WE_n <= ~op_wr;
        end else if (at_v3) begin
            SRAM_WE_n <= 1'b1;
            if (!op_wr) begin
                if (op_ram) cartram_data <= lane ? SRAM_D_in[15:8] : SRAM_D_in[7:0];
                else        cart_data    <= lane ? SRAM_D_in[15:8] : SRAM_D_in[7:0];
            end
        end
    end
endmodule
