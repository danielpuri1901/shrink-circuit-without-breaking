`timescale 1ns/1ps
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

wire [DATA_WIDTH:0] c;
wire [DATA_WIDTH:0] sum;

assign c[0] = 1'b0;

genvar i;
generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : g_add
        wire n1, n2, n3, p, n4, n5, n6;
        assign n1 = ~(adda[i] & addb[i]);
        assign n2 = ~(adda[i] & n1);
        assign n3 = ~(addb[i] & n1);
        assign p  = ~(n2 & n3);
        assign n4 = ~(p & c[i]);
        assign n5 = ~(p & n4);
        assign n6 = ~(c[i] & n4);
        assign sum[i]  = ~(n5 & n6);
        assign c[i+1]  = ~(n1 & n4);
    end
endgenerate

assign sum[DATA_WIDTH] = c[DATA_WIDTH];

reg stage1;
reg stage2;
reg stage3;

reg [DATA_WIDTH:0] p1;
reg [DATA_WIDTH:0] p2;
reg [DATA_WIDTH:0] p3;
reg [DATA_WIDTH:0] p4;

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        stage1 <= 1'b0;
        stage2 <= 1'b0;
        stage3 <= 1'b0;
        o_en   <= 1'b0;
        p1     <= 'd0;
        p2     <= 'd0;
        p3     <= 'd0;
        p4     <= 'd0;
    end
    else begin
        stage1 <= i_en;
        stage2 <= stage1;
        stage3 <= stage2;
        o_en   <= stage3;
        p1     <= sum;
        p2     <= p1;
        p3     <= p2;
        p4     <= p3;
    end
end

assign result = p4;

endmodule
