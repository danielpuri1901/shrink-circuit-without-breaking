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

wire sa  = a[N-1];
wire sb  = b[N-1];
wire agt = kc[N-1];

// Always compute a + (b ^ sub) + cin, then invert the sum when swapped
wire sub  = sa | ~sb | ~agt;
wire swap = (sa ^ sb) & ~agt;
wire cin  = sb ? sa : (~sa | agt);

wire [N:0] cy;
assign cy[0] = cin;

generate
	for (i = 0; i < N; i = i + 1) begin : add_bit
		wire y = b[i] ^ sub;
		wire s = a[i] ^ y ^ cy[i];
		assign c[i] = s ^ swap;
		assign cy[i+1] = (a[i] & y) | (cy[i] & (a[i] | y));
	end
endgenerate

endmodule
