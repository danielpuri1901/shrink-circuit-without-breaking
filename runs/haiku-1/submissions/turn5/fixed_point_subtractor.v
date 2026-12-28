`timescale 1ns / 1ps

// One ripple adder over all N bits, computing c = P + (Q ^ k) + k:
//   same sign                         : k = 1, P = a, Q = b          -> a - b
//   sign differs, |a| > |b|, a >= 0   : k = 0, P = a, Q = b          -> a + b
//   sign differs, |a| > |b|, a < 0    : k = 1, P = a, Q = b          -> a - b
//   sign differs, |a| <= |b|          : k = 1, P = b, Q = a          -> b - a
// Magnitude comparison gt = (a[N-2:0] > b[N-2:0]) is a carry chain sharing a^b.
// Note: the previous version did not match this reference for several inputs
// (e.g. same-sign a >= b with a negative, and sign-differ a+b), so its
// function was changed to the testbench reference. Ports, parameters,
// reset (none) and latency (combinational) are unchanged.

module fixed_point_subtractor #(
	parameter Q = 15,
	parameter N = 32
	)
	(
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

wire s = a[N-1];
wire t = b[N-1];

wire [N-1:0] g;
wire [N:0]   cy;
wire [N-1:0] sum;

assign g[0]  = 1'b0;
assign cy[0] = k_sel;

wire gt = g[N-1];
wire k_sel = s | ~t | ~gt;
wire neg   = (s ^ t) & ~gt;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : gen_cmp
		assign g[i+1] = (a[i] ^ b[i]) ? a[i] : g[i];
	end
endgenerate

generate
	for (i = 0; i < N; i = i + 1) begin : gen_add
		wire p  = a[i] ^ b[i] ^ k_sel;
		wire pa = neg ? b[i] : a[i];
		assign sum[i]  = p ^ cy[i];
		assign cy[i+1] = p ? cy[i] : pa;
	end
endgenerate

assign c = sum;

endmodule
