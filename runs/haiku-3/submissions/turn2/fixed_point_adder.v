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

wire [M-1:0] Bx = B ^ {M{t}};
wire [M:0]   cy;
wire [M-1:0] S;
wire [M:0]   P;

assign cy[0] = t;
assign P[0]  = 1'b0;

genvar i;
generate
	for (i = 0; i < M; i = i + 1) begin : g_add
		assign S[i]    = A[i] ^ Bx[i] ^ cy[i];
		assign cy[i+1] = (A[i] & Bx[i]) | (cy[i] & (A[i] | Bx[i]));
		assign P[i+1]  = P[i] | S[i];
	end
endgenerate

wire         cout = cy[M];
wire         nz   = P[M];
wire         neg  = t & ~cout;
wire [M-1:0] mag;

generate
	for (i = 0; i < M; i = i + 1) begin : g_fix
		assign mag[i] = S[i] ^ (neg & P[i]);
	end
endgenerate

wire top = t ? (sa ? (cout & nz) : ~cout) : sa;

assign c = {top, mag};

endmodule
