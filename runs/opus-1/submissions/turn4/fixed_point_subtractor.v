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

    // l: borrow chain (sub) / "a <= b" chain (add)
    // k: plain carry chain, independent of the mode
    // The mode select sits outside both chains.
    wire [N-1:0] l;
    wire [N-2:0] k;
    wire [N-2:0] s;

    assign l[0] = add;
    assign k[0] = 1'b0;

    genvar i;
    generate
        for (i = 0; i < N-1; i = i + 1) begin : g
            wire n1 = ~(a[i] & b[i]);
            wire n2 = ~(a[i] & ~b[i]);
            wire n3 = ~(b[i] & ~a[i]);
            wire p  = ~(n2 & n3);
            assign l[i+1] = ~(n3 & ~(l[i] & n2));
            if (i < N-2) begin : m
                assign k[i+1] = ~(n1 & ~(k[i] & p));
            end
            if (i == 0) begin : f
                assign s[i] = p;
            end
            else begin : r
                wire x = ~(~(sub & l[i]) & ~(add & k[i]));
                assign s[i] = p ^ x;
            end
        end
    endgenerate

    wire z  = ~|s;
    wire le = l[N-1];
    wire sg = ~(~(le & b[N-1]) & ~(~le & a[N-1]));

    assign c = {sg & ~(add & z), s};

endmodule
