`timescale 1ns/1ns
module multi_pipe_4bit#(
	parameter size = 4
)(
	input 						clk 		,   
	input 						rst_n		,
	input	[size-1:0]			mul_a		,
	input	[size-1:0]			mul_b		,
 
 	output	reg	[size*2-1:0]	mul_out		
);

parameter N = 2 * size;

// Stage 1 holds the operands, stage 2 holds the product
reg     [size-1:0]  a;
reg     [size-1:0]  b;
wire    [N-1:0]     prod;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        a       <= 'd0;
        b       <= 'd0;
        mul_out <= 'd0;
    end
    else begin
        a       <= mul_a;
        b       <= mul_b;
        mul_out <= prod;
    end
end

// Full adder, all inputs of one polarity: {carry, sum} in that polarity
function [1:0] fas;
    input x, y, c;
    reg n1, h, n2;
    begin
        n1  = ~(x & y);
        h   = ~(~(x & n1) & ~(y & n1));
        n2  = ~(h & c);
        fas = {~(n1 & n2), ~(~(h & n2) & ~(c & n2))};
    end
endfunction

// Full adder, x and y active low, c active high: {carry active low, sum active high}
function [1:0] fam;
    input x, y, c;
    reg n1, h, n2, t;
    begin
        n1  = ~(x & y);
        h   = ~(~(x & n1) & ~(y & n1));
        n2  = ~(h & c);
        t   = ~(h & n2);
        fam = {~(n1 & t), ~(t & ~(c & n2))};
    end
endfunction

// Half adder, x active low, y active high: {carry, sum} active high
function [1:0] ham;
    input x, y;
    reg n, c;
    begin
        n   = ~(x | y);
        c   = ~(x | n);
        ham = {c, ~(c | ~(y | n))};
    end
endfunction

generate
    if(size == 4) begin:g4
        // Active-low partial products, qj[i] = ~(a[i] & b[j])
        wire [3:0] q0 = ~(a & {4{b[0]}});
        wire [3:0] q1 = ~(a & {4{b[1]}});
        wire [3:0] q2 = ~(a & {4{b[2]}});
        wire [3:0] q3 = ~(a & {4{b[3]}});

        // Columns 0 and 1; the column 1 carry is a1b1 & p0
        wire p0 = ~q0[0];
        wire s2 = ~(q1[1] | p0);
        wire c1 = ~(q1[1] | q0[0]);
        wire o1 = ~(q0[1] & q1[0]);
        wire p1 = ~(c1 | ~o1);

        // Column 2
        wire p2, c2n;
        assign {c2n, p2} = fam(q0[2], q2[0], s2);

        // Column 3
        wire t3, u3n, k1n, k2n, k3, p3;
        assign {k1n, t3}  = fam(q0[3], q1[2], c1);
        assign {k2n, u3n} = fas(q2[1], q3[0], c2n);
        assign {k3, p3}   = ham(u3n, t3);

        // Column 4
        wire t4, u4n, m1n, m2n, m3, p4;
        assign {m1n, t4}  = fam(q1[3], q2[2], k3);
        assign {m2n, u4n} = fas(q3[1], k1n, k2n);
        assign {m3, p4}   = ham(u4n, t4);

        // Column 5
        wire y5n, n1n, n2n, p5;
        assign {n1n, y5n} = fas(q2[3], q3[2], m1n);
        assign {n2n, p5}  = fam(y5n, m2n, m3);

        // Columns 6 and 7
        wire p6n, p7n;
        assign {p7n, p6n} = fas(n1n, n2n, q3[3]);

        assign prod = {~p7n, ~p6n, p5, p4, p3, p2, p1, p0};
    end
    else begin:gn
        // Four partial products, as in the original structure
        wire [N-1:0] ax = a;
        wire [N-1:0] bx = b & 4'd15;
        assign prod = ax * bx;
    end
endgenerate

endmodule
