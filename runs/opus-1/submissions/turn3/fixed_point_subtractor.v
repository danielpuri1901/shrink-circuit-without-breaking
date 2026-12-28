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
    // Addition is done on the same borrow chain: a + b = a - ~b - 1.
    wire add = a[N-1] ^ b[N-1];
    wire sub = ~add;

    // yn: inverted borrow chain
    // gt: "a > b" chain when adding, constant 0 when subtracting
    wire [N-1:0] yn;
    wire [N-1:0] gt;
    wire [N-2:0] s;

    // Bit 0, simplified for borrow-in = add
    wire w0 = ~(b[0] | sub);
    wire t0 = ~(a[0] | ~(b[0] | add));
    assign s[0]  = a[0] ^ b[0];
    assign yn[0] = sub;
    assign gt[0] = 1'b0;
    assign yn[1] = ~(w0 | t0);
    assign gt[1] = a[0] & w0;

    genvar i;
    generate
        for (i = 1; i < N-1; i = i + 1) begin : g
            // dn = ~(b ^ add)
            wire w  = ~(b[i] | sub);
            wire m  = ~(~b[i] | add);
            wire dn = ~(w | m);
            // p = a ^ d
            wire v  = ~(a[i] | dn);
            wire un = ~(a[i] & dn);
            wire p  = ~(un & ~v);
            // s = p ^ y, sharing the borrow propagate term
            wire t  = ~(p | yn[i]);
            wire rn = ~(p & yn[i]);
            assign s[i] = ~(rn & ~t);
            assign yn[i+1] = ~(v | t);
            // when adding, w = ~b and p = (a == b)
            assign gt[i+1] = ~(~(a[i] & w) & ~(gt[i] & p));
        end
    endgenerate

    wire z  = ~|s;
    wire sg = ~(~(gt[N-1] & a[N-1]) & ~(~gt[N-1] & b[N-1]));

    assign c = {sg & ~(add & z), s};

endmodule
