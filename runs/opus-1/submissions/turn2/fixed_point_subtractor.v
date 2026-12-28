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

    // Signs differ: magnitudes are added. Signs equal: magnitudes are subtracted
    // as a + ~b + 1. A single adder chain serves both cases.
    wire add = a[N-1] ^ b[N-1];
    wire sub = ~add;

    // x: adder carry chain
    // gt: "a > b" chain, only meaningful when adding
    wire [N-2:0] x;
    wire [N-1:0] gt;
    wire [N-2:0] s;

    // Bit 0, simplified for carry-in = sub
    wire u0 = a[0] & ~b[0];
    wire v0 = ~a[0] & b[0];
    assign x[0]  = sub;
    assign gt[0] = 1'b0;
    assign s[0]  = ~(~u0 & ~v0) ;
    assign x[1]  = ~(~(a[0] & b[0]) & ~(~b[0] & sub));
    assign gt[1] = u0;

    genvar i;
    generate
        for (i = 1; i < N-1; i = i + 1) begin : g
            // d = b ^ sub
            wire e  = ~(b[i] & add);
            wire f  = ~(~b[i] & sub);
            wire d  = ~(e & f);
            // q = a ^ d
            wire gn = ~(a[i] & d);
            wire h  = ~(a[i] | d);
            wire q  = ~(h | ~gn);
            // s = q ^ x
            wire tn = ~(q & x[i]);
            wire r  = ~(q | x[i]);
            assign s[i] = ~(r | ~tn);
            // when adding, e = ~b
            wire v  = ~(e | a[i]);
            wire w  = ~(gt[i] | q);
            assign gt[i+1] = ~(v | w);
            if (i < N-2) begin : m
                assign x[i+1] = ~(gn & tn);
            end
        end
    endgenerate

    wire z  = ~|s;
    wire sg = ~(~(gt[N-1] & a[N-1]) & ~(~gt[N-1] & b[N-1]));

    assign c = {sg & ~(add & z), s};

endmodule
