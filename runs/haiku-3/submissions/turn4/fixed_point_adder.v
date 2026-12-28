`timescale 1ns / 1ps

module fixed_point_adder #(
	//Parameterized values
	parameter Q = 15,
	parameter N = 32
	)
	(
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

localparam M = N-1;

wire [M-1:0] A  = a[M-1:0];
wire [M-1:0] B  = b[M-1:0];
wire         sa = a[N-1];
wire         sb = b[N-1];
wire         t  = sa ^ sb;

wire [M-1:0] x = A ^ B;
wire [M:0]   lt;
wire [M:0]   ne;
wire [M:0]   d;

assign lt[0] = 1'b0;
assign ne[0] = 1'b0;
assign d[0]  = 1'b0;

genvar i;
generate
	for (i = 0; i < M; i = i + 1) begin : g_cmp
		assign lt[i+1] = x[i] ? B[i] : lt[i];
		assign ne[i+1] = ne[i] | x[i];
	end
endgenerate

wire         lt_all = lt[M];
wire         k      = t & ~lt_all;
wire [M-1:0] mag;

generate
	for (i = 0; i < M; i = i + 1) begin : g_add
		wire e = k ? B[i] : A[i];
		assign d[i+1] = x[i] ? e : d[i];
		assign mag[i] = x[i] ^ d[i];
	end
endgenerate

wire top = t ? (sa ? (~lt_all & ne[M]) : lt_all) : sa;

assign c = {top, mag};

endmodule
