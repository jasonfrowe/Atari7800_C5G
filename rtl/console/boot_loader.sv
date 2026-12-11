// ============================================================================
// boot_loader -- milestone 2's stand-in for the SD loader: copies a ROM
// image built into the bitstream (block RAM, from a hex file) into the
// SRAM through vcart_sram, then clears the cart RAM area, then says done.
// The core is held in reset until then. tools/a78tohex.py makes the hex file
// and the header include from an .a78.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module boot_loader #(
    parameter ROM_HEX   = "rom.hex",
    parameter ROM_BYTES = 32768         // a power of two, at least the ROM size
) (
    input  wire        clk,             // clk_vid
    input  wire        rst,
    input  wire [18:0] rom_size,        // bytes to copy
    output wire        ld_we,
    output wire [18:0] ld_addr,
    output wire [7:0]  ld_data,
    input  wire        ld_ack,
    output reg         done
);
    localparam AW = $clog2(ROM_BYTES);

    reg [7:0] rom [0:ROM_BYTES-1];
    initial $readmemh(ROM_HEX, rom);

    reg [18:0] idx;
    reg        ram_phase;           // 0: ROM, 1: clearing the cart RAM
    reg [7:0]  rom_q;
    always @(posedge clk) rom_q <= rom[idx[AW-1:0]];

    assign ld_we   = !done;
    assign ld_addr = ram_phase ? (19'h60000 + idx) : idx;
    assign ld_data = ram_phase ? 8'h00 : rom_q;

    always @(posedge clk) begin
        if (rst) begin
            idx <= 19'd0;
            ram_phase <= 1'b0;
            done <= 1'b0;
        end else if (!done && ld_ack) begin
            if (!ram_phase && idx == rom_size - 1'd1) begin
                ram_phase <= 1'b1;
                idx <= 19'd0;
            end else if (ram_phase && idx == 19'h1FFFF) begin
                done <= 1'b1;
            end else begin
                idx <= idx + 1'd1;
            end
        end
    end
endmodule
