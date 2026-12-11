// hdmi_timing -> test_pattern as in c5g_top, with the coordinates delayed to
// line up with rgb, for tb_pattern.
`timescale 1ns / 1ps
`default_nettype none
module pattern_m1 (
    input  wire        clk,
    input  wire        rst,
    output reg         de_d,
    output reg  [11:0] x_d,
    output reg  [11:0] y_d,
    output wire [23:0] rgb
);
    wire de, fs;
    /* verilator lint_off UNUSEDSIGNAL */
    wire hs, vs;
    /* verilator lint_on UNUSEDSIGNAL */
    wire [11:0] x, y;
    hdmi_timing u_t (.clk(clk), .rst(rst), .de(de), .hs(hs), .vs(vs), .x(x), .y(y), .frame_start(fs));
    test_pattern u_p (.clk(clk), .rst(rst), .de(de), .frame_start(fs), .x(x), .y(y), .rgb(rgb));
    always @(posedge clk) begin de_d <= de; x_d <= x; y_d <= y; end
endmodule
