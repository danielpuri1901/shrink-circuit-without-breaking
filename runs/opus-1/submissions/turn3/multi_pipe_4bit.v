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

wire    [N-1:0]     prod;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        mul_out <= 'd0;
    else
        mul_out <= prod;
end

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

// Full adder, all inputs active low: {carry active low, sum active high}
function [1:0] fal;
    input x, y, c;
    reg n, e, m;
    begin
        n   = ~(x | y);
        e   = ~(~(x | n) | ~(y | n));
        m   = ~(e | c);
        fal = {~(n | m), ~(m | ~(~(e & c)))};
    end
endfunction

// Reduced full adder, valid when x & y implies g.
// gn active low, x and y active high: {carry active high, sum active low}
function [1:0] far;
    input gn, x, y;
    reg on, c, t, w;
    begin
        on  = ~(x | y);
        c   = ~(gn | on);
        t   = ~(c & ~(x & y));
        w   = ~(on & gn);
        far = {c, ~(t & w)};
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
        // ---- Stage 1: columns 0 to 2 and the first adders of column 3 ----
        // Active-low partial products, qj[i] = ~(a[i] & b[j])
        wire [3:0] q0 = ~(mul_a & {4{mul_b[0]}});
        wire [2:0] q1 = ~(mul_a[2:0] & {3{mul_b[1]}});
        wire [1:0] q2 = ~(mul_a[1:0] & {2{mul_b[2]}});
        wire       q3 = ~(mul_a[0] & mul_b[3]);

        // Columns 0 and 1; the column 1 carry is a1b1 & p0
        wire p0 = ~q0[0];
        wire s2 = ~(q1[1] | p0);
        wire c1 = ~(q1[1] | q0[0]);
        wire o1 = ~(q0[1] & q1[0]);
        wire p1 = ~(c1 | ~o1);

        // Column 2
        wire p2, c2n;
        assign {c2n, p2} = fam(q0[2], q2[0], s2);

        // Column 3: c1 & c2 implies a1b2
        wire t3, u3n, k1n, k2;
        assign {k1n, t3} = fal(q0[3], q3, q1[2]);
        assign {k2, u3n} = far(q2[1], c1, ~c2n);

        // Pipeline registers; reset state is that of zero operands
        reg [3:1] a;
        reg [3:1] b;
        reg [2:0] pl;
        reg t3r, u3r, k1r, k2r;

        always @(posedge clk or negedge rst_n) begin
            if(!rst_n) begin
                a   <= 3'd0;
                b   <= 3'd0;
                pl  <= 3'd0;
                t3r <= 1'b0;
                k2r <= 1'b0;
                u3r <= 1'b1;
                k1r <= 1'b1;
            end
            else begin
                a   <= mul_a[3:1];
                b   <= mul_b[3:1];
                pl  <= {p2, p1, p0};
                t3r <= t3;
                k2r <= k2;
                u3r <= u3n;
                k1r <= k1n;
            end
        end

        // ---- Stage 2: end of column 3 and columns 4 to 7 ----
        wire q13 = ~(a[3] & b[1]);
        wire q22 = ~(a[2] & b[2]);
        wire q23 = ~(a[3] & b[2]);
        wire q31 = ~(a[1] & b[3]);
        wire q32 = ~(a[2] & b[3]);
        wire q33 = ~(a[3] & b[3]);

        wire k3, p3;
        assign {k3, p3}  = ham(u3r, t3r);

        // Column 4: k2 & k3 implies a2b2
        wire t4, u4n, m1n, m2, m3, p4;
        assign {m1n, t4} = fal(q13, q31, k1r);
        assign {m2, u4n} = far(q22, k2r, k3);
        assign {m3, p4}  = ham(u4n, t4);

        // Column 5: m2 & m3 implies a3b2
        wire u5n, n1n, n2, p5;
        assign {n2, u5n} = far(q23, m2, m3);
        assign {n1n, p5} = fal(q32, m1n, u5n);

        // Columns 6 and 7: n1 & n2 implies a3b3
        wire p6n, p7;
        assign {p7, p6n} = far(q33, n2, ~n1n);

        assign prod = {p7, ~p6n, p5, p4, p3, pl};
    end
    else begin:gn
        // Stage 1 holds the operands
        reg [size-1:0] a;
        reg [size-1:0] b;

        always @(posedge clk or negedge rst_n) begin
            if(!rst_n) begin
                a <= 'd0;
                b <= 'd0;
            end
            else begin
                a <= mul_a;
                b <= mul_b;
            end
        end

        // Four partial products, as in the original structure
        wire [N-1:0] ax = a;
        wire [N-1:0] bx = b & 4'd15;
        assign prod = ax * bx;
    end
endgenerate

endmodule
