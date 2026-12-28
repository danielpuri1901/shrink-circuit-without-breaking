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

wire [N-2:0] A = a[N-2:0];
wire [N-2:0] B = b[N-2:0];
wire sa = a[N-1];
wire sb = b[N-1];
wire mixed = sa ^ sb;
wire lt = (A < B);
wire fa = mixed & lt;
wire fb = mixed & ~lt;
wire [N-2:0] op1 = A ^ {(N-1){fa}};
wire [N-2:0] op2 = B ^ {(N-1){fb}};
wire [N-1:0] s = {op1, mixed} + {op2, mixed};
wire [N-2:0] mag = s[N-1:1];
wire nz = |mag;
wire top = mixed ? (sa ? (~lt & nz) : lt) : sa;

assign c = {top, mag};

endmodule
