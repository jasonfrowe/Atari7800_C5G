// ============================================================================
// framebuffer -- the core's picture, shown at 1280x720p60.
//
// Write side (clk_sys): the core's palette index (pix_index) for each
// visible pixel (ce_pix, outside HBlank and VBlank). Up to 320 pixels a line
// and 240 lines are kept; the picture is placed TOP lines down (the core
// shows 224 lines without overscan, so 8 centres it in 240). In 2600 mode
// (tia) the TIA's 160-pixel lines are written twice as wide, and from the
// top: a 2600 game uses up to about 240 lines.
//
// Read side (clk_video, 74.25 MHz): every buffer pixel is 4 x 3 screen
// pixels, so 320 x 240 fills 1280 x 720 exactly (16:9). With narrow (4:3),
// every buffer pixel is 3 x 3: the picture is 960 x 720 in the middle,
// black bars of 160 on either side. Index -> RGB through the
// core's NWARM palette (rtl/core/rtl/palettes/NWARM.hex).
//
// One frame of buffering, no synchronisation between the two sides: a
// moving object may tear across a line once in a while (the 7800 runs at
// about 60 Hz, as the HDMI side does).
//
// Read latency: 3 clocks (address, RAM, palette). de/hs/vs come out delayed
// to match.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module framebuffer #(
    parameter PALETTE = "rtl/palettes/NWARM.hex",
    parameter TOP     = 8
) (
    // write side
    input  wire        clk_sys,
    input  wire        ce_pix,
    input  wire        hblank,
    input  wire        vblank,
    input  wire [7:0]  pix_index,
    input  wire        tia,

    // read side
    input  wire        clk_video,
    input  wire        rst_video,
    input  wire        narrow,      // 4:3 (clk_video domain)
    output reg  [23:0] rgb,
    output reg         de,
    output reg         hs,
    output reg         vs
);
    localparam W = 320, H = 240;

    (* ramstyle = "M10K" *) reg [7:0] fb [0:W*H-1];
`ifdef VERILATOR
    // Block RAM comes up as zeros on the FPGA (index 0 is black); the
    // simulation needs it said.
    integer i;
    initial for (i = 0; i < W*H; i = i + 1) fb[i] = 8'd0;
`endif

    // ---- write ----
    reg [8:0]  wx;                  // pixel in the line
    reg [7:0]  wy;                  // line in the picture
    reg [16:0] wline;               // wy * 320
    reg        in_line, hb_d;
    reg        second;              // 2600: the pixel's second copy goes in next clock
    reg [16:0] second_a;
    reg [7:0]  second_d;
    wire [7:0] top = tia ? 8'd0 : TOP[7:0];
    // One write port (a block RAM has one): every write goes through we/wa/wd,
    // a clock after it is decided.
    reg        we;
    reg [16:0] wa;
    reg [7:0]  wd;
    always @(posedge clk_sys) if (we) fb[wa] <= wd;
    always @(posedge clk_sys) begin
        hb_d <= hblank;
        second <= 1'b0;
        we <= 1'b0;
        if (second) begin we <= 1'b1; wa <= second_a; wd <= second_d; end
        if (vblank) begin
            wy    <= 8'd0;
            wline <= {9'd0, top} * W;
            wx    <= 9'd0;
            in_line <= 1'b0;
        end else begin
            if (hblank && !hb_d && in_line) begin       // a visible line ended
                wy      <= wy + 1'd1;
                wline   <= wline + W;
                in_line <= 1'b0;
            end
            if (hblank) wx <= 9'd0;
            if (ce_pix && !hblank) begin
                in_line <= 1'b1;
                if (tia) begin
                    if (wx < W / 2 && {1'b0, wy} < H - top) begin
                        we <= 1'b1; wa <= wline + {7'd0, wx, 1'b0}; wd <= pix_index;
                        second   <= 1'b1;
                        second_a <= wline + {7'd0, wx, 1'b1};
                        second_d <= pix_index;
                    end
                end else if (wx < W && {1'b0, wy} < H - top) begin
                    we <= 1'b1; wa <= wline + {8'd0, wx}; wd <= pix_index;
                end
                wx <= wx + 1'd1;
            end
        end
    end

    // ---- read ----
    wire        t_de, t_hs, t_vs;
    /* verilator lint_off UNUSEDSIGNAL */
    wire        t_fs;
    /* verilator lint_on UNUSEDSIGNAL */
    wire [11:0] t_x, t_y;
    hdmi_timing u_timing (
        .clk(clk_video), .rst(rst_video),
        .de(t_de), .hs(t_hs), .vs(t_vs), .x(t_x), .y(t_y), .frame_start(t_fs));

    // Buffer coordinates by counting, as the test pattern does: x / 4 is a
    // shift; y / 3 and y * 320 step at the end of each line.
    reg [16:0] rline;               // (y / 3) * 320
    reg [1:0]  sub3;
    always @(posedge clk_video) begin
        if (rst_video || (t_x == 12'd1649 && t_y == 12'd749)) begin
            rline <= 17'd0;
            sub3  <= 2'd0;
        end else if (t_x == 12'd1649 && t_y < 12'd720) begin
            if (sub3 == 2'd2) begin sub3 <= 2'd0; rline <= rline + W; end
            else sub3 <= sub3 + 1'd1;
        end
    end

    // 4:3: x / 3 inside the 960-pixel window, by counting (as y / 3)
    reg [8:0]  hx;                  // buffer pixel
    reg [1:0]  h3;
    always @(posedge clk_video) begin
        if (t_x == 12'd159) begin
            hx <= 9'd0; h3 <= 2'd0;
        end else if (t_x >= 12'd160 && t_x < 12'd1119) begin
            if (h3 == 2'd2) begin h3 <= 2'd0; hx <= hx + 1'd1; end
            else h3 <= h3 + 1'd1;
        end
    end
    wire in_win = !narrow || (t_x >= 12'd160 && t_x < 12'd1120);
    reg  win1, win2;

    reg [16:0] raddr;
    reg [7:0]  ridx;
    reg [23:0] pal [0:255];
    initial $readmemh(PALETTE, pal);
    reg [1:0]  de_p, hs_p, vs_p;    // timing delayed to meet the RGB

    always @(posedge clk_video) begin
        raddr <= rline + (narrow ? {8'd0, hx} : {7'd0, t_x[11:2]});
        win1  <= in_win;
        ridx  <= fb[raddr];
        win2  <= win1;
        rgb   <= (de_p[1] && win2) ? pal[ridx] : 24'h000000;
        de_p  <= {de_p[0], t_de};
        hs_p  <= {hs_p[0], t_hs};
        vs_p  <= {vs_p[0], t_vs};
        de    <= de_p[1];
        hs    <= hs_p[1];
        vs    <= vs_p[1];
    end
endmodule
