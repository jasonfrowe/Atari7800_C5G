// ============================================================================
// hdmi_timing -- raster counters and syncs for one video mode.
//
// Defaults: CEA-861 1280x720p60 (VIC 4) at 74.25 MHz: 1650 x 750 total,
// syncs active high. Order per line: active, front porch, sync, back porch;
// the same per frame. Outputs are registered and aligned with each other:
// x/y are the coordinates of the pixel the same clock's de qualifies.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module hdmi_timing #(
    parameter H_ACTIVE = 1280,
    parameter H_FRONT  = 110,
    parameter H_SYNC   = 40,
    parameter H_BACK   = 220,
    parameter V_ACTIVE = 720,
    parameter V_FRONT  = 5,
    parameter V_SYNC   = 5,
    parameter V_BACK   = 20,
    parameter H_POL    = 1'b1,      // 1 = sync pulse is high
    parameter V_POL    = 1'b1
) (
    input  wire        clk,
    input  wire        rst,

    output reg         de,
    output reg         hs,
    output reg         vs,
    output reg  [11:0] x,
    output reg  [11:0] y,
    output reg         frame_start  // 1 clock, with the first active pixel's de
);
    localparam H_TOTAL = H_ACTIVE + H_FRONT + H_SYNC + H_BACK;
    localparam V_TOTAL = V_ACTIVE + V_FRONT + V_SYNC + V_BACK;

    reg [11:0] hc, vc;

    always @(posedge clk) begin
        if (rst) begin
            hc <= 0;
            vc <= 0;
        end else if (hc == H_TOTAL - 1) begin
            hc <= 0;
            vc <= (vc == V_TOTAL - 1) ? 12'd0 : vc + 1'd1;
        end else begin
            hc <= hc + 1'd1;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            de <= 0;
            hs <= ~H_POL;
            vs <= ~V_POL;
            x <= 0;
            y <= 0;
            frame_start <= 0;
        end else begin
            de <= (hc < H_ACTIVE) && (vc < V_ACTIVE);
            hs <= ((hc >= H_ACTIVE + H_FRONT) && (hc < H_ACTIVE + H_FRONT + H_SYNC)) ? H_POL : ~H_POL;
            // Whole lines of vertical sync, changing at the start of a line.
            vs <= ((vc >= V_ACTIVE + V_FRONT) && (vc < V_ACTIVE + V_FRONT + V_SYNC)) ? V_POL : ~V_POL;
            x <= hc;
            y <= vc;
            frame_start <= (hc == 0) && (vc == 0);
        end
    end
endmodule
