// The audio path of c5g_top (tone -> i2s_tx, right channel mutable), for tb_i2s.
`timescale 1ns / 1ps
`default_nettype none
module i2s_m1 (
    input  wire mclk,
    input  wire rst,
    input  wire mute,
    output wire sclk,
    output wire lrclk,
    output wire sd
);
    wire req;
    wire [15:0] sample;
    tone u_tone (.clk(mclk), .rst(rst), .step(req), .sample(sample));
    i2s_tx u_i2s (.mclk(mclk), .rst(rst), .left(sample), .right(mute ? 16'h0000 : sample),
                  .req(req), .sclk(sclk), .lrclk(lrclk), .sd(sd));
endmodule
