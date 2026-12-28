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

wire [N-1:0] x    = a ^ b;
wire [M:0]   gt;
wire [N:0]   cy;
wire         sa   = a[N-1];
wire         sb   = b[N-1];
wire         ge   = gt[M];
wire         sub  = (sa ^ sb) & ~(ge ^ sa);
wire         swap = sub & sb;

assign gt[0] = 1'b1;
assign cy[0] = sub;

genvar i;
generate
	for (i = 0; i < M; i = i + 1) begin : g_cmp
		assign gt[i+1] = x[i] ? a[i] : gt[i];
	end
	for (i = 0; i < N; i = i + 1) begin : g_add
		wire ui = swap ? b[i] : a[i];
		wire pi = x[i] ^ sub;
		assign c[i]    = pi ^ cy[i];
		assign cy[i+1] = pi ? cy[i] : ui;
	end
endgenerate

endmodule
