// ============================================================================
// menu_cart -- the cartridge the console boots into: the AstroCart menu
// (menu/, a 7800 program) with its SD card registers, and the loader that
// puts the chosen game into the SRAM (DECISIONS.md D11).
//
// While menu_mode:
//   * the core's cart is a 32K linear ROM at $8000 (the menu, block RAM,
//     MENU_HEX) with 16K of RAM at $4000 (block RAM; the menu's variables
//     and the SD sector buffer at $4000-$41FF);
//   * registers at $0460-$046F (the core's ext window), as AstroCart V4's
//     (rtl/dev/devcart_top.v), the part its menu uses:
//       write $0  command: 1 initialise the card
//                          2 read block LBA into $4000-$41FF
//                          3 read block LBA into the SRAM at LDPTR; LDPTR += 512
//                          4 the same without the block's first 128 bytes (the
//                            .a78 header, kept here); LDPTR += 384
//                          5 launch the loaded game
//                          6 clear the counts and the save RAM; disarm
//                            the write-back
//                          7 arm the write-back (see "Saves" below)
//                        LBA += 1 after each good read.
//             $1-$4  LBA (little endian)   $5-$7  LDPTR
//             $8     $26: the file being loaded is a 2600 image (C5G menu;
//                    cleared by command 6)
//             $9     bit 0: command 3 reads into the save RAM at
//                    LDPTR[14:0] instead of the SRAM (cleared by command 6)
//             $A-$F  ignored
//       read  $0  status: 7 busy, 6 card ready, 5 block-addressed card,
//                 4 write failures (never), 3-0 SD error
//             $1  $A7   $2  version
//             $3  saves: 7 armed, 6 changes not yet written, 5 writing,
//                 4 a write failed since the last arm
//             $4  blocks written (low byte)   $5  write failures (low byte)
//             $8-$B  LBA   $C-$E  LDPTR
//   * the SRAM is free (the core runs from block RAM), so the loader writes
//     the game there through vcart_sram's load port, one byte per clk_sys.
//
// 2600 images (no header) are loaded whole with command 3; the bytes also
// go to the core's 2600 bank-switch detector (det_*, detect2600 in
// console.sv), started by command 6 and ended at the launch.
//
// SRAM layout: the ROM from 0 (loaded bytes = `loaded`, up to 512K), the
// cart RAM at the top. Up to 384K of ROM the cart RAM is 128K at $60000
// (the most any mapper uses); above that it is the largest power of two
// that fits above the ROM (64K .. 16K). With less than 16K left (a 512K
// ROM; some want 16K of RAM at $4000 too) the cart RAM is the menu's 16K
// of block RAM, which the game does not otherwise use (ram_bram; ram_en
// low keeps it out of the SRAM).
//
// Saves (High Score Cart and SaveKey; DECISIONS.md D22): one 32K save RAM
// in block RAM, port A the core's (core_wrap: the HSC's RAM at $1000-$17FF
// of it, the SaveKey's 24LC256 all of it), port B here. Before the launch
// the menu reads the save file into it (register $9, command 3) and arms
// the write-back (command 7). Each 512-byte block remembers the LBA it was
// read from, so the file may lie in pieces. Blocks the game writes are
// marked; SAVE_IDLE clocks after the last write each marked block is
// written back to its LBA. The reset button (rst) does not touch this part
// or the SD card's interface (rst_pwr only): after a reset the menu's core
// is held until the marked blocks are on the card.
//
// Launch (5): the game's cart RAM area in the SRAM is cleared, the cart
// settings are taken from the kept header (as the MiSTer wrapper reads
// them: bytes 49-52 size, 53-54 flags, 58 save, 59-61 "ACM", 63 XM, 64
// mapper for v4 headers), menu_mode drops and the core is reset into the
// game (a clean start, as a power cycle with the cart in). The reset is
// held until the fire buttons are released (btn_held), so the game does not
// start with the button that chose it still down.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module menu_cart #(
    parameter MENU_HEX  = "menu.hex",
    parameter FREQ      = 14_318_182,
    parameter SD_SLOW   = FREQ / 700_000,
    parameter SD_FAST   = 2,                    // SCK = FREQ / 4 = 3.6 MHz
    parameter SD_BOOT   = FREQ / 20,
    parameter RESET_CLKS = 4096,                // core reset at launch
    parameter SAVE_IDLE = FREQ / 2              // quiet time before a save is written
) (
    input  wire        clk,                     // clk_sys
    input  wire        rst,                     // reset button or power-up: back to the menu
    input  wire        rst_pwr,                 // power-up only: the SD card and the saves
    input  wire        btn_held,                // a fire button is down

    output reg         menu_mode,
    output reg         core_reset,              // hold the core in reset

    // the core's cart while menu_mode (1 clk latency, as block RAM)
    input  wire [24:0] cart_addr,
    output reg  [7:0]  cart_data,
    input  wire [17:0] cartram_addr,
    input  wire        cartram_wr,
    input  wire [7:0]  cartram_wrdata,
    output reg  [7:0]  cartram_data,

    // the save RAM's port A (core_wrap; 1 clk latency)
    input  wire [14:0] bk_addr,
    input  wire        bk_we,
    input  wire [7:0]  bk_wdata,
    output reg  [7:0]  bk_q,
    output wire [2:0]  save_led,                // armed, waiting/writing, a write failed

    // register window
    input  wire        ext_wr,
    input  wire [3:0]  ext_addr,
    input  wire [7:0]  ext_wdata,
    output reg  [7:0]  ext_rdata,

    // the game's cart settings, valid after launch
    output reg  [15:0] g_flags,
    output reg  [7:0]  g_mapper,
    output reg  [7:0]  g_save,
    output reg  [7:0]  g_xm,
    output reg  [31:0] g_size,
    output reg         g_math,
    output reg         g_tia,                   // a 2600 game: the core starts in 2600 mode
    // where the cart RAM lies in the SRAM (vcart_sram)
    output reg  [18:0] ram_base,
    output reg  [16:0] ram_mask,
    output reg         ram_en,
    output reg         ram_bram,                // the cart RAM is the menu's RAM (16K)

    // the loaded bytes, for detect2600
    output reg         det_start,
    output reg         det_valid,
    output reg  [18:0] det_addr,
    output reg  [7:0]  det_data,
    output reg         det_end,
    output wire [31:0] det_size,                // bytes loaded so far (detect2600 reads it at det_end)

    // SRAM load port (vcart_sram; one write per clk_sys while ld_we)
    output reg         ld_we,
    output reg  [18:0] ld_addr,
    output reg  [7:0]  ld_data,

    // SD card (SPI mode)
    output wire        sd_cs,
    output wire        sd_sck,
    output wire        sd_mosi,
    input  wire        sd_miso
);
    localparam [7:0] VERSION = 8'h02;

    // ---- menu ROM and RAM ---------------------------------------------------
    reg [7:0] rom [0:32767];
    initial $readmemh(MENU_HEX, rom);
    always @(posedge clk) cart_data <= rom[cart_addr[14:0]];

    // RAM: port A the core, port B the SD sector buffer. Quartus' true
    // dual-port template: each port reads and writes on its own.
    (* ramstyle = "M10K, no_rw_check" *) reg [7:0] ram [0:16383];
    reg        buf_we;
    reg [13:0] buf_addr;
    reg [7:0]  buf_data;
    /* verilator lint_off UNUSEDSIGNAL */
    reg [7:0]  buf_q;
    /* verilator lint_on UNUSEDSIGNAL */
    always @(posedge clk) begin
        if (cartram_wr && (menu_mode || ram_bram)) ram[cartram_addr[13:0]] <= cartram_wrdata;
        cartram_data <= ram[cartram_addr[13:0]];
    end
    always @(posedge clk) begin
        if (buf_we) ram[buf_addr] <= buf_data;
        buf_q <= ram[buf_addr];
    end

    // ---- SD card ------------------------------------------------------------
    reg         sd_init, sd_rd;
    wire        sd_bv, sd_busy, sd_ready, sd_hc;
    wire [7:0]  sd_bd;
    wire [3:0]  sd_err;
    /* verilator lint_off UNUSEDSIGNAL */
    wire [7:0]  sd_r1;
    /* verilator lint_on UNUSEDSIGNAL */
    wire        sd_wreq;
    reg  [31:0] lba;
    reg         sv_wr, sv_wv;
    reg  [7:0]  sv_wd;
    reg  [31:0] sv_lba;
    wire        sv_active;

    sd_spi #(.FREQ(FREQ), .SLOW_HALF(SD_SLOW), .FAST_HALF(SD_FAST), .BOOT_CLKS(SD_BOOT)) u_sd (
        .clk(clk), .rst_n(~rst_pwr),
        .sd_cs(sd_cs), .sd_sck(sd_sck), .sd_mosi(sd_mosi), .sd_miso(sd_miso),
        .init(sd_init), .rd(sd_rd), .lba(sv_active ? sv_lba : lba),
        .wr(sv_wr), .wreq(sd_wreq), .wv(sv_wv), .wd(sv_wd),
        .stall(1'b0), .bv(sd_bv), .bd(sd_bd), .busy(sd_busy), .ready(sd_ready), .hc(sd_hc),
        .err(sd_err), .dbg_r1(sd_r1));

    // ---- save RAM ------------------------------------------------------------
    (* ramstyle = "M10K, no_rw_check" *) reg [7:0] sram_bk [0:32767];
    reg         bkb_we;
    reg  [14:0] bkb_addr;
    reg  [7:0]  bkb_data;
    reg  [7:0]  bkb_q;
    always @(posedge clk) begin
        if (bk_we) sram_bk[bk_addr] <= bk_wdata;
        bk_q <= sram_bk[bk_addr];
    end
    reg  [14:0] sv_raddr;
    wire [14:0] bkb_a = sv_active ? sv_raddr : bkb_addr;    // the write-back reads, the menu's commands write
    always @(posedge clk) begin
        if (bkb_we) sram_bk[bkb_a] <= bkb_data;
        bkb_q <= sram_bk[bkb_a];
    end

    // ---- registers and commands --------------------------------------------
    reg  [18:0] ldptr;
    reg  [2:0]  cmd;                // the command being run
    reg         run;                // a command is under way
    reg         go;                 // started the SD part, waiting for busy
    reg  [8:0]  bcount;             // byte of the block
    reg  [7:0]  hdr [0:64];         // header bytes 0-64 of the last command-4 block
    reg  [19:0] loaded;             // ROM bytes written since command 6 / start (up to 512K)
    reg         clearing;
    reg  [16:0] clr;
    reg         to_save;                        // register $9 bit 0
    reg         sclr;                           // command 6: clearing the save RAM
    // the write-back (reset by rst_pwr only)
    reg  [31:0] blk_lba [0:63];
    reg  [63:0] blk_ok;                         // read from the card: has an LBA
    reg  [63:0] blk_dirty;
    reg         sv_arm;
    reg  [1:0]  sv_st;                          // 0 idle, 1 start, 2 feed, 3 wait for the card
    reg  [5:0]  sv_blk;
    reg  [9:0]  sv_n;
    reg  [1:0]  sv_get;                         // byte asked of the RAM: 2 clocks to q
    reg         sv_seen, sv_fail;
    reg  [7:0]  sv_saves, sv_errs;
    reg  [25:0] sv_idle;
    reg  [5:0]  rd_blk;                         // save block command 3 is reading
    reg         rec_p, arm_p, disarm_p;         // from the commands to the write-back
    reg  [31:0] rec_lba;
    wire [63:0] sv_todo = blk_dirty & blk_ok;
    assign sv_active = (sv_st != 2'd0);
    wire        sv_pending = sv_arm && (sv_todo != 64'd0);
    assign save_led = {sv_fail, sv_pending || sv_active, sv_arm};
    function [5:0] first_set;                   // lowest set bit of a 64-bit mask
        input [63:0] m;
        integer i;
        begin
            first_set = 6'd0;
            for (i = 63; i >= 0; i = i - 1) if (m[i]) first_set = i[5:0];
        end
    endfunction
    reg  [12:0] rcnt;
    reg         is2600;
    reg         wait_rel;                       // launched: waiting for the buttons to be released

    wire busy = run || clearing || sclr || sd_busy || sv_active;
    assign det_size = {12'd0, loaded};

    always @(posedge clk) begin
        case (ext_addr)
            4'h0: ext_rdata <= {busy, sd_ready, sd_hc, 1'b0, sd_err};
            4'h1: ext_rdata <= 8'hA7;
            4'h2: ext_rdata <= VERSION;
            4'h3: ext_rdata <= {sv_arm, sv_pending, sv_active, sv_fail, 4'd0};
            4'h4: ext_rdata <= sv_saves;
            4'h5: ext_rdata <= sv_errs;
            4'h8: ext_rdata <= lba[7:0];
            4'h9: ext_rdata <= lba[15:8];
            4'hA: ext_rdata <= lba[23:16];
            4'hB: ext_rdata <= lba[31:24];
            4'hC: ext_rdata <= ldptr[7:0];
            4'hD: ext_rdata <= ldptr[15:8];
            4'hE: ext_rdata <= {5'd0, ldptr[18:16]};
            default: ext_rdata <= 8'h00;
        endcase
    end

    // header fields -> game settings
    wire [31:0] h_size = {hdr[49], hdr[50], hdr[51], hdr[52]};
    wire        h_v4   = hdr[0] >= 8'd4;
    // the ROM's end in the SRAM: the header's size when it is smaller than
    // what was loaded (the last block carries the card's slack)
    wire [19:0] rom_end = (!is2600 && h_size != 32'd0 && h_size < {12'd0, loaded}) ? h_size[19:0] : loaded;

    integer k;
    always @(posedge clk) begin
        sd_init <= 1'b0;
        sd_rd   <= 1'b0;
        buf_we  <= 1'b0;
        ld_we   <= 1'b0;
        det_start <= 1'b0;
        det_valid <= 1'b0;
        det_end   <= 1'b0;
        bkb_we  <= 1'b0;
        rec_p <= 1'b0; arm_p <= 1'b0; disarm_p <= 1'b0;
        if (rst) begin
            is2600 <= 1'b0; g_tia <= 1'b0; wait_rel <= 1'b0;
            to_save <= 1'b0; sclr <= 1'b0;
            ram_base <= 19'h60000; ram_mask <= 17'h1FFFF; ram_en <= 1'b1; ram_bram <= 1'b0;
            menu_mode  <= 1'b1;
            core_reset <= 1'b1;
            rcnt       <= RESET_CLKS[12:0];
            run <= 1'b0; go <= 1'b0; clearing <= 1'b0;
            lba <= 32'd0; ldptr <= 19'd0; loaded <= 20'd0;
            g_flags <= 16'd0; g_mapper <= 8'd0; g_save <= 8'd0; g_xm <= 8'd0;
            g_size <= 32'd0; g_math <= 1'b0;
            for (k = 0; k <= 64; k = k + 1) hdr[k] <= 8'd0;
        end else begin
            // the core's reset after power-up or a launch (counting only once
            // the buttons are up)
            if (wait_rel) begin
                if (!btn_held) wait_rel <= 1'b0;
            end else if (rcnt != 13'd0) rcnt <= rcnt - 1'd1;
            // (and, back in the menu after the reset button, until the
            // game's last saves are on the card)
            core_reset <= (rcnt != 13'd0) || wait_rel || (menu_mode && (sv_pending || sv_active));

            // register writes (only while the menu runs)
            if (ext_wr && menu_mode) begin
                case (ext_addr)
                    4'h0: if (!busy) begin
                        cmd <= ext_wdata[2:0];
                        case (ext_wdata[2:0])
                            3'd1: begin sd_init <= 1'b1; run <= 1'b1; go <= 1'b1; end
                            3'd2, 3'd3, 3'd4: begin sd_rd <= 1'b1; run <= 1'b1; go <= 1'b1; bcount <= 9'd0;
                                                    rd_blk <= ldptr[14:9]; end
                            3'd5: begin
                                clearing <= 1'b1; clr <= 17'd0; det_end <= 1'b1;
                                // the cart RAM: 128K at $60000, or what fits above the ROM
                                ram_en <= 1'b1; ram_bram <= 1'b0;
                                if      (rom_end <= 20'h60000) begin ram_mask <= 17'h1FFFF; ram_base <= 19'h60000; end
                                else if (rom_end <= 20'h70000) begin ram_mask <= 17'h0FFFF; ram_base <= 19'h70000; end
                                else if (rom_end <= 20'h78000) begin ram_mask <= 17'h07FFF; ram_base <= 19'h78000; end
                                else if (rom_end <= 20'h7C000) begin ram_mask <= 17'h03FFF; ram_base <= 19'h7C000; end
                                else begin ram_mask <= 17'h03FFF; ram_base <= 19'h7C000; ram_en <= 1'b0; ram_bram <= 1'b1; end
                            end
                            3'd6: begin loaded <= 20'd0; is2600 <= 1'b0; det_start <= 1'b1;
                                        to_save <= 1'b0; sclr <= 1'b1; bkb_addr <= 15'd0; disarm_p <= 1'b1; end
                            3'd7: arm_p <= 1'b1;
                            default: ;
                        endcase
                    end
                    4'h1: lba[7:0]   <= ext_wdata;
                    4'h2: lba[15:8]  <= ext_wdata;
                    4'h3: lba[23:16] <= ext_wdata;
                    4'h4: lba[31:24] <= ext_wdata;
                    4'h5: ldptr[7:0]   <= ext_wdata;
                    4'h6: ldptr[15:8]  <= ext_wdata;
                    4'h7: ldptr[18:16] <= ext_wdata[2:0];
                    4'h8: is2600 <= (ext_wdata == 8'h26);
                    4'h9: to_save <= ext_wdata[0];
                    default: ;
                endcase
            end

            // SD data bytes
            if (run && sd_bv) begin
                bcount <= bcount + 1'd1;
                case (cmd)
                    3'd2: begin buf_we <= 1'b1; buf_addr <= {5'd0, bcount}; buf_data <= sd_bd; end
                    3'd3: if (to_save) begin
                              bkb_we <= 1'b1; bkb_addr <= ldptr[14:0]; bkb_data <= sd_bd;
                              ldptr <= ldptr + 1'd1;
                          end else if (!loaded[19]) begin           // (512K at most: the last block's slack must not wrap onto the start)
                              ld_we <= 1'b1; ld_addr <= ldptr; ld_data <= sd_bd;
                              det_valid <= 1'b1; det_addr <= ldptr; det_data <= sd_bd;
                              ldptr <= ldptr + 1'd1; loaded <= loaded + 1'd1;
                          end
                    3'd4: if (bcount < 9'd128) begin
                              if (bcount <= 9'd64) hdr[bcount[6:0]] <= sd_bd;
                          end else if (!loaded[19]) begin           // (512K at most: the last block's slack must not wrap onto the start)
                              ld_we <= 1'b1; ld_addr <= ldptr; ld_data <= sd_bd;
                              det_valid <= 1'b1; det_addr <= ldptr; det_data <= sd_bd;
                              ldptr <= ldptr + 1'd1; loaded <= loaded + 1'd1;
                          end
                    default: ;
                endcase
            end

            // end of an SD command
            if (run) begin
                if (go) begin
                    if (sd_busy) go <= 1'b0;          // the SD part took it
                end else if (!sd_busy) begin
                    run <= 1'b0;
                    if (cmd != 3'd1 && sd_err == 4'd0) lba <= lba + 1'd1;
                    if (cmd == 3'd3 && to_save && sd_err == 4'd0) begin rec_p <= 1'b1; rec_lba <= lba; end
                end
            end

            // the save RAM's cleared at command 6 (port B, a byte a clock)
            if (sclr) begin
                bkb_we   <= 1'b1;
                bkb_data <= 8'h00;
                if (bkb_we) bkb_addr <= bkb_addr + 1'd1;
                if (bkb_we && bkb_addr == 15'h7FFF) begin sclr <= 1'b0; bkb_we <= 1'b0; end
            end

            // launch: clear the cart RAM area, take the header, start the game
            if (clearing) begin
                ld_we   <= 1'b1;
                ld_we   <= ram_en;
                ld_addr <= ram_base + {2'b00, clr};
                ld_data <= 8'h00;
                buf_we   <= ram_bram;
                buf_addr <= clr[13:0];
                buf_data <= 8'h00;
                clr     <= clr + 1'd1;
                if (clr == ram_mask) begin
                    clearing  <= 1'b0;
                    menu_mode <= 1'b0;
                    rcnt      <= RESET_CLKS[12:0];
                    wait_rel  <= 1'b1;
                    core_reset <= 1'b1;
                    g_tia    <= is2600;
                    if (is2600) begin
                        g_flags <= 16'd0; g_save <= 8'd0; g_math <= 1'b0; g_xm <= 8'd0; g_mapper <= 8'd0;
                        g_size  <= {12'd0, loaded};
                    end else begin
                        g_flags  <= {hdr[53], hdr[54]};
                        g_save   <= hdr[58];
                        g_math   <= (hdr[59] == "A") && (hdr[60] == "C") && (hdr[61] == "M");
                        g_xm     <= hdr[63];
                        g_mapper <= h_v4 ? hdr[64] : 8'd0;
                        g_size   <= (h_size != 32'd0 && h_size < {12'd0, loaded}) ? h_size : {12'd0, loaded};
                    end
                end
            end
        end
    end

    // ---- the write-back ---------------------------------------------------------
    integer b;
    always @(posedge clk) begin
        sv_wr <= 1'b0;
        sv_wv <= 1'b0;
        if (rst_pwr) begin
            blk_ok <= 64'd0; blk_dirty <= 64'd0; sv_arm <= 1'b0; sv_st <= 2'd0;
            sv_saves <= 8'd0; sv_errs <= 8'd0; sv_idle <= 26'd0; sv_fail <= 1'b0; sv_get <= 2'd0;
            sv_blk <= 6'd0; sv_n <= 10'd0; sv_seen <= 1'b0; sv_lba <= 32'd0; sv_raddr <= 15'd0;
            for (b = 0; b < 64; b = b + 1) blk_lba[b] <= 32'd0;
        end else begin
            if (sv_idle != SAVE_IDLE[25:0]) sv_idle <= sv_idle + 1'd1;
            if (bk_we && !menu_mode) sv_idle <= 26'd0;
            if (disarm_p) begin sv_arm <= 1'b0; blk_ok <= 64'd0; blk_dirty <= 64'd0; end
            if (rec_p)    begin blk_lba[rd_blk] <= rec_lba; blk_ok[rd_blk] <= 1'b1; end
            if (arm_p)    begin sv_arm <= 1'b1; sv_fail <= 1'b0; end

            case (sv_st)
                2'd0: if (sv_pending && !run && !clearing && !sclr && !sd_busy &&
                          (menu_mode || sv_idle == SAVE_IDLE[25:0])) begin
                    sv_blk <= first_set(sv_todo);
                    sv_lba <= blk_lba[first_set(sv_todo)];
                    sv_st  <= 2'd1;
                end
                2'd1: begin
                    blk_dirty[sv_blk] <= 1'b0;      // (a write from now on marks it again)
                    sv_wr <= 1'b1; sv_n <= 10'd0; sv_seen <= 1'b0; sv_get <= 2'd0;
                    sv_st <= 2'd2;
                end
                2'd2: begin
                    if (sd_busy) sv_seen <= 1'b1;
                    if (sd_wreq) begin
                        sv_raddr <= {sv_blk, sv_n[8:0]};
                        sv_get   <= 2'd1;
                    end else if (sv_get == 2'd1) sv_get <= 2'd2;
                    else if (sv_get == 2'd2) begin
                        sv_get <= 2'd0;
                        sv_wv  <= 1'b1;
                        sv_wd  <= bkb_q;
                        sv_n   <= sv_n + 1'd1;
                    end
                    if (sv_seen && !sd_busy) sv_st <= 2'd3;
                end
                default: begin
                    if (sd_err != 4'd0) begin sv_errs <= sv_errs + 1'd1; sv_fail <= 1'b1; end
                    else                       sv_saves <= sv_saves + 1'd1;
                    sv_st <= 2'd0;
                end
            endcase
            // a game write in the same clock as the clear in state 1 wins
            if (bk_we && !menu_mode) blk_dirty[bk_addr[14:9]] <= 1'b1;
        end
    end
endmodule
