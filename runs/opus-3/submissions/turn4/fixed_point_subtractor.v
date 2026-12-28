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
wire [N-1:1] g;   // a > b so far, only meaningful when signs differ

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : s
		if (i == 0) begin : f
			wire n1 = ~(a[i] & b[i]);
			wire n2 = ~(a[i] & n1);
			wire n3 = ~(b[i] & n1);
			assign c[i]   = ~(n2 & n3);
			assign y[i+1] = n3 & ~(n1 & ~e);
			assign g[i+1] = ~n2;
		end else begin : r
			wire bx = b[i] ^ e;
			wire n1 = ~(a[i] & bx);
			wire w  = ~(a[i] | bx);
			wire np = ~(n1 & ~w);
			wire m  = ~(~np & y[i]);
			assign c[i]   = m & ~(np & ~y[i]);
			assign y[i+1] = ~(n1 & m);
			assign g[i+1] = ~(~(~np & a[i]) & ~(np & g[i]));
		end
	end
endgenerate

wire gt = g[N-1];
wire z  = ~(|c[N-2:0]);

assign c[N-1] = ~(~(a[N-1] & gt) & ~(b[N-1] & ~gt)) & ~(ns & z);

endmodule
