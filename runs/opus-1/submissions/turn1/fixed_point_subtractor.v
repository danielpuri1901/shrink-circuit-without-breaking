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
    wire ns  = ~(a[N-1] & b[N-1]);
    wire add = ~(~(a[N-1] & ns) & ~(b[N-1] & ns));
    wire sub = ~add;

    // l: borrow chain (sub) / "a <= b" chain (add)
    // k: carry chain, only meaningful when adding
    // x: selected carry or borrow
    wire [N-1:0] l;
    wire [N-2:0] x;
    wire [N-2:0] s;

    assign l[0] = add;
    assign x[0] = 1'b0;

    genvar i;
    generate
        for (i = 0; i < N-1; i = i + 1) begin : g
            wire n1 = ~(a[i] & b[i]);
            wire n2 = ~(a[i] & n1);
            wire n3 = ~(b[i] & n1);
            wire p  = ~(n2 & n3);
            wire n5 = ~(p & x[i]);
            assign s[i] = ~(~(p & n5) & ~(x[i] & n5));
            assign l[i+1] = ~(n3 & ~(l[i] & n2));
            if (i < N-2) begin : m
                wire k = ~(n1 & n5);
                assign x[i+1] = ~(~(sub & l[i+1]) & ~(add & k));
            end
        end
    endgenerate

    wire z  = ~|s;
    wire le = l[N-1];
    wire sg = ~(~(le & b[N-1]) & ~(~le & a[N-1]));

    assign c = {sg & ~(add & z), s};

endmodule
