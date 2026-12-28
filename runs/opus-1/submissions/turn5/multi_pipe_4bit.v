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
        // ---- Stage 1: columns 0 to 3 and the first adders of column 4 ----
        // Active-low partial products, qj[i] = ~(a[i] & b[j])
        wire [3:0] q0 = ~(mul_a & {4{mul_b[0]}});
        wire [3:0] q1 = ~(mul_a & {4{mul_b[1]}});
        wire [3:0] q2 = ~(mul_a & {4{mul_b[2]}});
        wire [3:0] q3 = ~(mul_a & {4{mul_b[3]}});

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
        wire t3, u3n, k1n, k2, k3, p3;
        assign {k1n, t3} = fal(q0[3], q3[0], q1[2]);
        assign {k2, u3n} = far(q2[1], c1, ~c2n);
        assign {k3, p3}  = ham(u3n, t3);

        // Column 4: k2 & k3 implies a2b2
        wire t4, u4n, m1n, m2;
        assign {m1n, t4} = fal(q1[3], q3[1], k1n);
        assign {m2, u4n} = far(q2[2], k2, k3);

        // Pipeline registers (11 bits); reset state is that of zero operands
        reg [3:0] pl;
        reg t4r, u4r, m1r, m2r, q23r, q32r, q33r;

        always @(posedge clk or negedge rst_n) begin
            if(!rst_n) begin
                pl   <= 4'd0;
                t4r  <= 1'b0;
                m2r  <= 1'b0;
                u4r  <= 1'b1;
                m1r  <= 1'b1;
                q23r <= 1'b1;
                q32r <= 1'b1;
                q33r <= 1'b1;
            end
            else begin
                pl   <= {p3, p2, p1, p0};
                t4r  <= t4;
                m2r  <= m2;
                u4r  <= u4n;
                m1r  <= m1n;
                q23r <= q2[3];
                q32r <= q3[2];
                q33r <= q3[3];
            end
        end

        // ---- Stage 2: end of column 4 and columns 5 to 7 ----
        wire m3, p4;
        assign {m3, p4}  = ham(u4r, t4r);

        // Column 5: m2 & m3 implies a3b2
        wire u5n, n1n, n2, p5;
        assign {n2, u5n} = far(q23r, m2r, m3);
        assign {n1n, p5} = fal(q32r, m1r, u5n);

        // Columns 6 and 7: n1 & n2 implies a3b3
        wire p6n, p7;
        assign {p7, p6n} = far(q33r, n2, ~n1n);

        assign prod = {p7, ~p6n, p5, p4, pl};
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
