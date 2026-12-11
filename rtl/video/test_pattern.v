// ============================================================================
// test_pattern -- milestone 1 picture for 1280x720.
//
//   * eight colour bars (white, yellow, cyan, green, magenta, red, blue,
//     black) in the top half;
//   * a grey ramp (256 steps, 5 pixels each) below them;
//   * a 4x3 checkerboard in the bottom half: one square per 7800 pixel at the planned
//     scale (320x240 -> 1280x720), alternating, so a scaler or a soft edge
//     on the TV shows as blur or moire;
//   * a one-pixel white border around the whole active area (every edge
//     must be visible on a TV that does not overscan);
//   * a 32x32 square that moves one pixel per frame (the picture is live).
//
// One clock of latency: rgb belongs to the de/hs/vs delayed by one clock.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module test_pattern (
    input  wire        clk,
    input  wire        rst,
    input  wire        de,
    input  wire        frame_start,
    input  wire [11:0] x,
    input  wire [11:0] y,
    output reg  [23:0] rgb          // R[23:16] G[15:8] B[7:0]
);
    reg [10:0] bx, by;              // the moving square's corner
    reg        dx, dy;              // direction: 1 = increasing

    always @(posedge clk) begin
        if (rst) begin
            bx <= 0;  by <= 0;  dx <= 1;  dy <= 1;
        end else if (frame_start) begin
            if (dx) begin if (bx == 11'd1248) dx <= 0; else bx <= bx + 1'd1; end
            else    begin if (bx == 11'd0)     dx <= 1; else bx <= bx - 1'd1; end
            if (dy) begin if (by == 11'd688)  dy <= 0; else by <= by + 1'd1; end
            else    begin if (by == 11'd0)     dy <= 1; else by <= by - 1'd1; end
        end
    end

    // x / 160, x / 5 and (y / 3) & 1 as counters that step with x and y
    // (dividers are too slow at 74.25 MHz). They are updated on the same
    // clock edge as hdmi_timing's x/y, from the old x/y: x runs 0..1649 and
    // then wraps, y steps at the end of each line and wraps after 749.
    reg [2:0] bar;  reg [7:0] sub160;            // x / 160, x % 160
    reg [7:0] ramp; reg [2:0] sub5;              // x / 5,   x % 5
    reg       y3b;  reg [1:0] sub3;              // (y / 3) & 1, y % 3
    always @(posedge clk) begin
        if (rst || x == 12'd1649) begin
            bar <= 3'd0;  sub160 <= 8'd0;
            ramp <= 8'd0; sub5 <= 3'd0;
        end else begin
            if (sub160 == 8'd159) begin sub160 <= 8'd0; bar <= bar + 1'd1; end
            else sub160 <= sub160 + 1'd1;
            if (sub5 == 3'd4) begin sub5 <= 3'd0; ramp <= ramp + 1'd1; end
            else sub5 <= sub5 + 1'd1;
        end
        if (rst || (x == 12'd1649 && y == 12'd749)) begin
            y3b <= 1'b0;  sub3 <= 2'd0;
        end else if (x == 12'd1649) begin
            if (sub3 == 2'd2) begin sub3 <= 2'd0; y3b <= ~y3b; end
            else sub3 <= sub3 + 1'd1;
        end
    end
    wire        chk = x[2] ^ y3b;                    // checkerboard: 4 wide, 3 high
    wire        border = (x == 12'd0) || (x == 12'd1279) || (y == 12'd0) || (y == 12'd719);
    wire        square = ({1'b0, x} >= {2'b0, bx}) && ({1'b0, x} < {2'b0, bx} + 13'd32) &&
                         ({1'b0, y} >= {2'b0, by}) && ({1'b0, y} < {2'b0, by} + 13'd32);

    reg [23:0] bar_rgb;
    always @(*) begin
        case (bar)
            3'd0: bar_rgb = 24'hFFFFFF;
            3'd1: bar_rgb = 24'hFFFF00;
            3'd2: bar_rgb = 24'h00FFFF;
            3'd3: bar_rgb = 24'h00FF00;
            3'd4: bar_rgb = 24'hFF00FF;
            3'd5: bar_rgb = 24'hFF0000;
            3'd6: bar_rgb = 24'h0000FF;
            default: bar_rgb = 24'h000000;
        endcase
    end

    always @(posedge clk) begin
        if (!de)          rgb <= 24'h000000;
        else if (border)  rgb <= 24'hFFFFFF;
        else if (square)  rgb <= 24'hFF8000;
        else if (y < 12'd300) rgb <= bar_rgb;
        else if (y < 12'd360) rgb <= {ramp, ramp, ramp};
        else              rgb <= chk ? 24'hC0C0C0 : 24'h202020;
    end
endmodule
