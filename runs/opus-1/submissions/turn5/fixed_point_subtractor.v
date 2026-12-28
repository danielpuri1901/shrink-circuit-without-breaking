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

    // Signs differ: magnitudes are added. Signs equal: magnitudes are subtracted.
    wire add = a[N-1] ^ b[N-1];
    wire sub = ~add;

    // x: single carry chain of a + (b ^ sub) + sub
    // l: "a <= b" chain, only meaningful when adding (then v == b)
    wire [N-1:0] l;
    wire [N-1:0] x;
    wire [N-2:0] s;

    // Bit 0: carry-in and operand inversion cancel in the sum
    wire g0 = a[0] & b[0];
    wire h0 = ~(b[0] & ~a[0]);
    wire j0 = ~(a[0] & ~b[0]);

    assign l[0] = 1'b1;
    assign x[0] = sub;
    assign s[0] = ~(h0 & j0);
    assign l[1] = j0;
    assign x[1] = h0 & ~(add & ~g0);

    genvar i;
    generate
        for (i = 1; i < N-1; i = i + 1) begin : g
            wire v  = ~(~(b[i] & add) & ~(~b[i] & sub));
            wire n1 = ~(a[i] & v);
            wire n2 = ~(a[i] & n1);
            wire n3 = ~(v & n1);
            wire w  = ~(n2 & n3);
            wire n5 = ~(w & x[i]);
            assign s[i]   = ~(~(w & n5) & ~(x[i] & n5));
            assign x[i+1] = ~(n1 & n5);
            assign l[i+1] = ~(n3 & ~(l[i] & n2));
        end
    endgenerate

    wire z  = ~|s;
    wire le = l[N-1];
    wire sg = ~(~(le & b[N-1]) & ~(~le & a[N-1]));

    assign c = {sg & ~(add & z), s};

endmodule
