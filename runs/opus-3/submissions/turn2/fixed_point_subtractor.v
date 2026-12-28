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

// signs differ: magnitudes are added, otherwise subtracted
wire ns = ~(a[N-1] & b[N-1]);
wire d  = ~(~(a[N-1] & ns) & ~(b[N-1] & ns));
wire e  = ~d;

wire [N-1:0] k;   // pure carry chain of a + b
wire [N-1:0] l;   // pure borrow chain of a - b; gives a <= b when d = 1

assign k[0] = 1'b0;
assign l[0] = d;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : g
		wire n1 = ~(a[i] & b[i]);
		wire n2 = ~(a[i] & n1);
		wire n3 = ~(b[i] & n1);
		wire p  = ~(n2 & n3);
		assign k[i+1] = ~(n1 & ~(p & k[i]));
		assign l[i+1] = ~(n3 & ~(n2 & l[i]));
		if (i == 0) begin : f
			assign c[i] = p;
		end else begin : r
			// select carry or borrow outside of the chains
			wire x = ~(~(d & k[i]) & ~(e & l[i]));
			wire m = ~(p & x);
			assign c[i] = ~(~(p & m) & ~(x & m));
		end
	end
endgenerate

wire le = l[N-1];
wire z  = ~(|c[N-2:0]);

assign c[N-1] = ~(~(b[N-1] & le) & ~(a[N-1] & ~le)) & ~(ns & z);

endmodule
