`timescale 1ns / 1ps

module adder_pipe_64bit
#(
    parameter DATA_WIDTH = 64,
    parameter STG_WIDTH = 16
)
(
    input clk,
    input rst_n,
    input i_en,
    input [DATA_WIDTH-1:0] adda,
    input [DATA_WIDTH-1:0] addb,
    output [DATA_WIDTH:0] result,
    output reg o_en
);

reg stage1;
reg stage2;
reg stage3;

reg [DATA_WIDTH:0] sum_ff1;
reg [DATA_WIDTH:0] sum_ff2;
reg [DATA_WIDTH:0] sum_ff3;
reg [DATA_WIDTH:0] sum_ff4;

// Ripple-carry adder: returns {carry_out, sum}
function [DATA_WIDTH:0] ripple_add;
    input [DATA_WIDTH-1:0] x;
    input [DATA_WIDTH-1:0] y;
    integer i;
    reg c;
    reg p;
    reg g;
    reg m;
    reg k;
    reg [DATA_WIDTH:0] r;
    begin
        c = 1'b0;
        for (i = 0; i < DATA_WIDTH; i = i + 1) begin
            p = x[i] ^ y[i];
            g = x[i] & y[i];
            m = p & c;
            k = ~(p | c);
            r[i] = ~(m | k);
            c = g | m;
        end
        r[DATA_WIDTH] = c;
        ripple_add = r;
    end
endfunction

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        stage1 <= 1'b0;
        stage2 <= 1'b0;
        stage3 <= 1'b0;
        o_en <= 1'b0;
    end
    else begin
        stage1 <= i_en;
        stage2 <= stage1;
        stage3 <= stage2;
        o_en <= stage3;
    end
end

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        sum_ff1 <= 'd0;
        sum_ff2 <= 'd0;
        sum_ff3 <= 'd0;
        sum_ff4 <= 'd0;
    end
    else begin
        sum_ff1 <= ripple_add(adda, addb);
        sum_ff2 <= sum_ff1;
        sum_ff3 <= sum_ff2;
        sum_ff4 <= sum_ff3;
    end
end

assign result = sum_ff4;

endmodule
