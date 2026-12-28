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
wire t2 = ~(a[N-1] & ns);
wire t3 = ~(b[N-1] & ns);
wire ne = ~(t2 & t3);   // signs differ
wire e  = ~ne;          // signs equal

wire [N-1:1] t;   // carry (add) or borrow (subtract) into each bit
wire [N-1:1] l;   // borrow of a - b; when signs differ it means a <= b

genvar i;
generate
	for (i = 0; i < N-1; i = i + 1) begin : s
		wire n1 = ~(a[i] & b[i]);
		wire n2 = ~(a[i] & n1);
		wire n3 = ~(b[i] & n1);
		wire p  = ~(n2 & n3);
		if (i == 0) begin : f
			wire k = ~(n2 & ne);
			assign l[i+1] = ~(n3 & k);
			wire u = ~(ne & n1);
			wire v = ~(l[i+1] & u);
			assign t[i+1] = ~v;
			assign c[i]   = p;
		end else begin : r
			wire k = ~(n2 & l[i]);
			assign l[i+1] = ~(n3 & k);
			wire m  = ~(p & t[i]);
			wire m2 = ~(p & m);
			wire m3 = ~(t[i] & m);
			assign c[i] = ~(m2 & m3);
			// carry of the addition, only meaningful when signs differ
			wire cy = ~(n1 & m);
			wire u  = ~(e & l[i+1]);
			wire v  = ~(ne & cy);
			assign t[i+1] = ~(u & v);
		end
	end
endgenerate

wire le = l[N-1];
wire nz = |c[N-2:0];
wire w  = ~(~(a[N-1] & ~le) & ~(b[N-1] & le));

assign c[N-1] = ~(ns & ~(nz & w));

endmodule
