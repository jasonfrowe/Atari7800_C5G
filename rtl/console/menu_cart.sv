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
//                          6 clear the counts
//                          7 High Score Cart block (accepted, not used yet)
//                        LBA += 1 after each good read.
//             $1-$4  LBA (little endian)   $5-$7  LDPTR
//             $8     $26: the file being loaded is a 2600 image (C5G menu;
//                    cleared by command 6)          $9-$F ignored
//       read  $0  status: 7 busy, 6 card ready, 5 block-addressed card,
//                 4 write failures (never), 3-0 SD error
//             $1  $A7   $2  version   $8-$B  LBA   $C-$E  LDPTR
//   * the SRAM is free (the core runs from block RAM), so the loader writes
//     the game there through vcart_sram's load port, one byte per clk_sys.
//
// 2600 images (no header) are loaded whole with command 3; the bytes also
// go to the core's 2600 bank-switch detector (det_*, detect2600 in
// console.sv), started by command 6 and ended at the launch.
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
    parameter RESET_CLKS = 4096                 // core reset at launch
) (
    input  wire        clk,                     // clk_sys
    input  wire        rst,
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
    localparam [7:0] VERSION = 8'h01;

    // ---- menu ROM and RAM ---------------------------------------------------
    reg [7:0] rom [0:32767];
    initial $readmemh(MENU_HEX, rom);
    always @(posedge clk) cart_data <= rom[cart_addr[14:0]];

    // RAM: port A the core, port B the SD sector buffer. Quartus' true
    // dual-port template: each port reads and writes on its own.
    (* ramstyle = "M10K, no_rw_check" *) reg [7:0] ram [0:16383];
    reg        buf_we;
    reg [8:0]  buf_addr;
    reg [7:0]  buf_data;
    /* verilator lint_off UNUSEDSIGNAL */
    reg [7:0]  buf_q;
    /* verilator lint_on UNUSEDSIGNAL */
    always @(posedge clk) begin
        if (cartram_wr && menu_mode) ram[cartram_addr[13:0]] <= cartram_wrdata;
        cartram_data <= ram[cartram_addr[13:0]];
    end
    always @(posedge clk) begin
        if (buf_we) ram[{5'd0, buf_addr}] <= buf_data;
        buf_q <= ram[{5'd0, buf_addr}];
    end

    // ---- SD card ------------------------------------------------------------
    reg         sd_init, sd_rd;
    wire        sd_bv, sd_busy, sd_ready, sd_hc;
    wire [7:0]  sd_bd;
    wire [3:0]  sd_err;
    /* verilator lint_off UNUSEDSIGNAL */
    wire        sd_wreq;
    wire [7:0]  sd_r1;
    /* verilator lint_on UNUSEDSIGNAL */
    reg  [31:0] lba;

    sd_spi #(.FREQ(FREQ), .SLOW_HALF(SD_SLOW), .FAST_HALF(SD_FAST), .BOOT_CLKS(SD_BOOT)) u_sd (
        .clk(clk), .rst_n(~rst),
        .sd_cs(sd_cs), .sd_sck(sd_sck), .sd_mosi(sd_mosi), .sd_miso(sd_miso),
        .init(sd_init), .rd(sd_rd), .lba(lba), .wr(1'b0), .wreq(sd_wreq), .wv(1'b0), .wd(8'h00),
        .stall(1'b0), .bv(sd_bv), .bd(sd_bd), .busy(sd_busy), .ready(sd_ready), .hc(sd_hc),
        .err(sd_err), .dbg_r1(sd_r1));

    // ---- registers and commands --------------------------------------------
    reg  [18:0] ldptr;
    reg  [2:0]  cmd;                // the command being run
    reg         run;                // a command is under way
    reg         go;                 // started the SD part, waiting for busy
    reg  [8:0]  bcount;             // byte of the block
    reg  [7:0]  hdr [0:64];         // header bytes 0-64 of the last command-4 block
    reg  [18:0] loaded;             // ROM bytes written since command 6 / start
    reg         clearing;
    reg  [16:0] clr;
    reg  [12:0] rcnt;
    reg         is2600;
    reg         wait_rel;                       // launched: waiting for the buttons to be released

    wire busy = run || clearing || sd_busy;
    assign det_size = {13'd0, loaded};

    always @(posedge clk) begin
        case (ext_addr)
            4'h0: ext_rdata <= {busy, sd_ready, sd_hc, 1'b0, sd_err};
            4'h1: ext_rdata <= 8'hA7;
            4'h2: ext_rdata <= VERSION;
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

    integer k;
    always @(posedge clk) begin
        sd_init <= 1'b0;
        sd_rd   <= 1'b0;
        buf_we  <= 1'b0;
        ld_we   <= 1'b0;
        det_start <= 1'b0;
        det_valid <= 1'b0;
        det_end   <= 1'b0;
        if (rst) begin
            is2600 <= 1'b0; g_tia <= 1'b0; wait_rel <= 1'b0;
            menu_mode  <= 1'b1;
            core_reset <= 1'b1;
            rcnt       <= RESET_CLKS[12:0];
            run <= 1'b0; go <= 1'b0; clearing <= 1'b0;
            lba <= 32'd0; ldptr <= 19'd0; loaded <= 19'd0;
            g_flags <= 16'd0; g_mapper <= 8'd0; g_save <= 8'd0; g_xm <= 8'd0;
            g_size <= 32'd0; g_math <= 1'b0;
            for (k = 0; k <= 64; k = k + 1) hdr[k] <= 8'd0;
        end else begin
            // the core's reset after power-up or a launch (counting only once
            // the buttons are up)
            if (wait_rel) begin
                if (!btn_held) wait_rel <= 1'b0;
            end else if (rcnt != 13'd0) rcnt <= rcnt - 1'd1;
            core_reset <= (rcnt != 13'd0) || wait_rel;

            // register writes (only while the menu runs)
            if (ext_wr && menu_mode) begin
                case (ext_addr)
                    4'h0: if (!busy) begin
                        cmd <= ext_wdata[2:0];
                        case (ext_wdata[2:0])
                            3'd1: begin sd_init <= 1'b1; run <= 1'b1; go <= 1'b1; end
                            3'd2, 3'd3, 3'd4: begin sd_rd <= 1'b1; run <= 1'b1; go <= 1'b1; bcount <= 9'd0; end
                            3'd5: begin clearing <= 1'b1; clr <= 17'd0; det_end <= 1'b1; end
                            3'd6: begin loaded <= 19'd0; is2600 <= 1'b0; det_start <= 1'b1; end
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
                    default: ;
                endcase
            end

            // SD data bytes
            if (run && sd_bv) begin
                bcount <= bcount + 1'd1;
                case (cmd)
                    3'd2: begin buf_we <= 1'b1; buf_addr <= bcount; buf_data <= sd_bd; end
                    3'd3: begin ld_we <= 1'b1; ld_addr <= ldptr; ld_data <= sd_bd;
                                det_valid <= 1'b1; det_addr <= ldptr; det_data <= sd_bd;
                                ldptr <= ldptr + 1'd1; loaded <= loaded + 1'd1; end
                    3'd4: if (bcount < 9'd128) begin
                              if (bcount <= 9'd64) hdr[bcount[6:0]] <= sd_bd;
                          end else begin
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
                end
            end

            // launch: clear the cart RAM area, take the header, start the game
            if (clearing) begin
                ld_we   <= 1'b1;
                ld_addr <= 19'h60000 + {2'b00, clr};
                ld_data <= 8'h00;
                clr     <= clr + 1'd1;
                if (clr == 17'h1FFFF) begin
                    clearing  <= 1'b0;
                    menu_mode <= 1'b0;
                    rcnt      <= RESET_CLKS[12:0];
                    wait_rel  <= 1'b1;
                    core_reset <= 1'b1;
                    g_tia    <= is2600;
                    if (is2600) begin
                        g_flags <= 16'd0; g_save <= 8'd0; g_math <= 1'b0; g_xm <= 8'd0; g_mapper <= 8'd0;
                        g_size  <= {13'd0, loaded};
                    end else begin
                        g_flags  <= {hdr[53], hdr[54]};
                        g_save   <= hdr[58];
                        g_math   <= (hdr[59] == "A") && (hdr[60] == "C") && (hdr[61] == "M");
                        g_xm     <= hdr[63];
                        g_mapper <= h_v4 ? hdr[64] : 8'd0;
                        g_size   <= (h_size != 32'd0 && h_size < {13'd0, loaded}) ? h_size : {13'd0, loaded};
                    end
                end
            end
        end
    end
endmodule
