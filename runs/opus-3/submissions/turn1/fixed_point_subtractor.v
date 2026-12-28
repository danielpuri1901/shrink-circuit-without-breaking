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

wire [N-1:0] x;   // selected carry / borrow
wire [N-1:0] l;   // borrow chain; gives a <= b when d = 1

assign x[0] = 1'b0;
assign l[0] = d;

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : g
		wire n1 = ~(a[i] & b[i]);
		wire n2 = ~(a[i] & n1);
		wire n3 = ~(b[i] & n1);
		wire p  = ~(n2 & n3);
		wire m  = ~(p & x[i]);
		wire t  = ~(n2 & l[i]);
		wire k  = ~(n1 & m);
		assign c[i]   = ~(~(p & m) & ~(x[i] & m));
		assign l[i+1] = ~(n3 & t);
		assign x[i+1] = ~(~(d & k) & ~(e & l[i+1]));
	end
endgenerate

wire le = l[N-1];
wire z  = ~(|c[N-2:0]);

assign c[N-1] = ~(~(b[N-1] & le) & ~(a[N-1] & ~le)) & ~(ns & z);

endmodule
