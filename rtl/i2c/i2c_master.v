// ============================================================================
// i2c_master -- register writes and reads on an open-drain I2C bus.
//
//   write (rd = 0): S, dev+W, b1, b2, P
//   read  (rd = 1): S, dev+W, b1, Sr, dev+R, <byte> with NACK, P
//
// b1 is the register address (for the SSM2603: address << 1 | data bit 8),
// b2 the data. A byte that is not acknowledged ends the transaction with a
// stop and sets `nack`.
//
// Each bit is four quarter periods: SDA changes while SCL is low (Q0),
// SCL rises (Q1), SDA is sampled at the end of Q1 (after SCL has been high
// for a quarter period), SCL stays high (Q2) and falls (Q3). A slave holding
// SCL low stretches Q1. The outputs are registered: 1 = released (pulled up
// on the board), 0 = driven low.
// ============================================================================

`timescale 1ns / 1ps
`default_nettype none

module i2c_master #(
    parameter CLK_HZ = 50_000_000,
    parameter I2C_HZ = 100_000
) (
    input  wire       clk,
    input  wire       rst,

    input  wire       start,        // 1 clock while !busy
    input  wire       rd,
    input  wire [6:0] dev,
    input  wire [7:0] b1,
    input  wire [7:0] b2,
    output reg        busy,
    output reg        done,         // 1 clock at the end
    output reg        nack,         // valid with done
    output reg  [7:0] rdata,        // valid with done (reads)

    output reg        scl_o,
    output reg        sda_o,
    input  wire       scl_i,
    input  wire       sda_i
);
    localparam integer Q = CLK_HZ / (4 * I2C_HZ);

    // Program steps
    localparam [2:0] OP_START = 3'd0, OP_WBYTE = 3'd1, OP_RBYTE = 3'd2,
                     OP_STOP  = 3'd3, OP_END   = 3'd4;

    reg        rd_r;
    reg [6:0]  dev_r;
    reg [7:0]  b1_r, b2_r;
    reg [2:0]  pc;
    reg [3:0]  bitn;                // 0..7 data, 8 = acknowledge
    reg [1:0]  ph;
    reg [15:0] qcnt;
    reg [7:0]  rsh;

    // write: 0 S, 1 dev+W, 2 b1, 3 b2, 4 P, 5 end
    // read : 0 S, 1 dev+W, 2 b1, 3 Sr, 4 dev+R, 5 read, 6 P, 7 end
    reg [2:0] op;
    reg [7:0] wbyte;
    always @(*) begin
        wbyte = 8'h00;
        if (!rd_r) begin
            case (pc)
                3'd0: op = OP_START;
                3'd1: begin op = OP_WBYTE; wbyte = {dev_r, 1'b0}; end
                3'd2: begin op = OP_WBYTE; wbyte = b1_r; end
                3'd3: begin op = OP_WBYTE; wbyte = b2_r; end
                3'd4: op = OP_STOP;
                default: op = OP_END;
            endcase
        end else begin
            case (pc)
                3'd0: op = OP_START;
                3'd1: begin op = OP_WBYTE; wbyte = {dev_r, 1'b0}; end
                3'd2: begin op = OP_WBYTE; wbyte = b1_r; end
                3'd3: op = OP_START;
                3'd4: begin op = OP_WBYTE; wbyte = {dev_r, 1'b1}; end
                3'd5: op = OP_RBYTE;
                3'd6: op = OP_STOP;
                default: op = OP_END;
            endcase
        end
    end

    wire [2:0] stop_pc = rd_r ? 3'd6 : 3'd4;
    wire       data_bit = (op == OP_WBYTE && bitn < 4'd8) ? wbyte[3'd7 - bitn[2:0]] : 1'b1;

    // Bus levels for the current step and quarter
    reg scl_n, sda_n;
    always @(*) begin
        scl_n = 1'b1;
        sda_n = 1'b1;
        if (busy) begin
            case (op)
                OP_START: begin
                    // Q0 keeps SCL where it was: high on an idle bus (first
                    // start), low after a byte (repeated start).
                    scl_n = (ph == 2'd0) ? (pc == 3'd0) : (ph != 2'd3);
                    sda_n = (ph <= 2'd1);
                end
                OP_WBYTE, OP_RBYTE: begin
                    scl_n = (ph == 2'd1) || (ph == 2'd2);
                    sda_n = (op == OP_WBYTE) ? data_bit : 1'b1;   // read: release; NACK too
                end
                OP_STOP: begin
                    scl_n = (ph != 2'd0);
                    sda_n = (ph >= 2'd2);
                end
                default: begin
                    scl_n = 1'b1;
                    sda_n = 1'b1;
                end
            endcase
        end
    end

    always @(posedge clk) begin
        scl_o <= scl_n;
        sda_o <= sda_n;
    end

    always @(posedge clk) begin
        done <= 1'b0;
        if (rst) begin
            busy  <= 1'b0;
            nack  <= 1'b0;
            rdata <= 8'h00;
            pc    <= 3'd0;
            bitn  <= 4'd0;
            ph    <= 2'd0;
            qcnt  <= 16'd0;
        end else if (!busy) begin
            if (start) begin
                busy  <= 1'b1;
                nack  <= 1'b0;
                rd_r  <= rd;
                dev_r <= dev;
                b1_r  <= b1;
                b2_r  <= b2;
                pc    <= 3'd0;
                bitn  <= 4'd0;
                ph    <= 2'd0;
                qcnt  <= 16'd0;
            end
        end else if (op == OP_END) begin
            busy  <= 1'b0;
            done  <= 1'b1;
            rdata <= rsh;
        end else if (qcnt != Q[15:0] - 16'd1) begin
            qcnt <= qcnt + 1'd1;
        end else if (ph == 2'd1 && !scl_i) begin
            // clock stretching: wait for SCL to really be high
        end else begin
            qcnt <= 16'd0;
            ph   <= ph + 1'd1;
            if (ph == 2'd1 && (op == OP_WBYTE || op == OP_RBYTE)) begin
                if (op == OP_RBYTE && bitn < 4'd8)
                    rsh <= {rsh[6:0], sda_i};
                if (op == OP_WBYTE && bitn == 4'd8 && sda_i)
                    nack <= 1'b1;
            end
            if (ph == 2'd3) begin
                if ((op == OP_WBYTE || op == OP_RBYTE) && bitn != 4'd8) begin
                    bitn <= bitn + 1'd1;
                end else begin
                    bitn <= 4'd0;
                    pc   <= (op == OP_WBYTE && nack) ? stop_pc : pc + 1'd1;
                end
            end
        end
    end
endmodule
