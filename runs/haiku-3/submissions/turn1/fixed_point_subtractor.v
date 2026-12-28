`timescale 1ns / 1ps

module fixed_point_subtractor #(
	parameter Q = 15,
	parameter N = 32
	)
	(
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

// Magnitude compare: kc[N-1] = (a[N-2:0] > b[N-2:0])
wire [N-1:0] kc;
assign kc[0] = 1'b0;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : cmp
		assign kc[i+1] = (a[i] & ~b[i]) | ((a[i] | ~b[i]) & kc[i]);
	end
endgenerate

wire agt = kc[N-1];
wire sa = a[N-1];
wire sb = b[N-1];

// a + b when a is positive, b is negative and |a| > |b|; otherwise a - b or b - a
wire add  = ~sa & sb & agt;
wire sub  = ~add;
wire swap = (sa ^ sb) & ~agt;

wire [N-1:0] x = swap ? b : a;
wire [N-1:0] y = (swap ? a : b) ^ {N{sub}};

// Single ripple-carry adder: x + y + sub
wire [N:0] cy;
assign cy[0] = sub;

generate
	for (i = 0; i < N; i = i + 1) begin : add_bit
		wire p = x[i] ^ y[i];
		assign c[i] = p ^ cy[i];
		assign cy[i+1] = (x[i] & y[i]) | (p & cy[i]);
	end
endgenerate

endmodule
