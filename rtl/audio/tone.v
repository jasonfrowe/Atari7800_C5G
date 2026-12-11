// ============================================================================
// tone -- a 1 kHz sine at 48 kHz: 48 samples a period, amplitude 16384
// (-6 dBFS). Steps once per `step` pulse. Table made by
//   round(16384 * sin(2 pi i / 48)), i = 0..47
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module tone (
    input  wire        clk,
    input  wire        rst,
    input  wire        step,
    output reg  [15:0] sample
);
    reg [5:0] i;
    reg [15:0] s;

    always @(*) begin
        case (i)
            6'd0 : s = 16'h0000;
            6'd1 : s = 16'h085B;
            6'd2 : s = 16'h1090;
            6'd3 : s = 16'h187E;
            6'd4 : s = 16'h2000;
            6'd5 : s = 16'h26F6;
            6'd6 : s = 16'h2D41;
            6'd7 : s = 16'h32C6;
            6'd8 : s = 16'h376D;
            6'd9 : s = 16'h3B21;
            6'd10: s = 16'h3DD2;
            6'd11: s = 16'h3F74;
            6'd12: s = 16'h4000;
            6'd13: s = 16'h3F74;
            6'd14: s = 16'h3DD2;
            6'd15: s = 16'h3B21;
            6'd16: s = 16'h376D;
            6'd17: s = 16'h32C6;
            6'd18: s = 16'h2D41;
            6'd19: s = 16'h26F6;
            6'd20: s = 16'h2000;
            6'd21: s = 16'h187E;
            6'd22: s = 16'h1090;
            6'd23: s = 16'h085B;
            6'd24: s = 16'h0000;
            6'd25: s = 16'hF7A5;
            6'd26: s = 16'hEF70;
            6'd27: s = 16'hE782;
            6'd28: s = 16'hE000;
            6'd29: s = 16'hD90A;
            6'd30: s = 16'hD2BF;
            6'd31: s = 16'hCD3A;
            6'd32: s = 16'hC893;
            6'd33: s = 16'hC4DF;
            6'd34: s = 16'hC22E;
            6'd35: s = 16'hC08C;
            6'd36: s = 16'hC000;
            6'd37: s = 16'hC08C;
            6'd38: s = 16'hC22E;
            6'd39: s = 16'hC4DF;
            6'd40: s = 16'hC893;
            6'd41: s = 16'hCD3A;
            6'd42: s = 16'hD2BF;
            6'd43: s = 16'hD90A;
            6'd44: s = 16'hE000;
            6'd45: s = 16'hE782;
            6'd46: s = 16'hEF70;
            6'd47: s = 16'hF7A5;
            default: s = 16'h0000;
        endcase
    end

    always @(posedge clk) begin
        if (rst) begin
            i      <= 6'd0;
            sample <= 16'h0000;
        end else if (step) begin
            sample <= s;
            i      <= (i == 6'd47) ? 6'd0 : i + 1'd1;
        end
    end
endmodule
