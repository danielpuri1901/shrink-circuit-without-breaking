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
wire e  = ~(ns & (a[N-1] | b[N-1]));   // signs equal

wire [N-1:1] y;   // carry of a + (b ^ e) + e
wire [N-1:1] v;   // a <= b so far, only meaningful when signs differ

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : g
		if (i == 0) begin : f
			wire n1 = ~(a[i] & b[i]);
			wire n2 = ~(a[i] & n1);
			wire n3 = ~(b[i] & n1);
			assign c[i]   = ~(n2 & n3);
			assign y[i+1] = n3 & ~(n1 & ~e);
			assign v[i+1] = n2;
		end else begin : r
			wire bx = b[i] ^ e;
			wire n1 = ~(a[i] & bx);
			wire n2 = ~(a[i] & n1);
			wire n3 = ~(bx & n1);
			wire p  = ~(n2 & n3);
			wire m  = ~(p & y[i]);
			assign c[i]   = ~(~(p & m) & ~(y[i] & m));
			assign y[i+1] = ~(n1 & m);
			assign v[i+1] = ~(n3 & ~(n2 & v[i]));
		end
	end
endgenerate

wire le = v[N-1];
wire z  = ~(|c[N-2:0]);

assign c[N-1] = ~(~(b[N-1] & le) & ~(a[N-1] & ~le)) & ~(ns & z);

endmodule
