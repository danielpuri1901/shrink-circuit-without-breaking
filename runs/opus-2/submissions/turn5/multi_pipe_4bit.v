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

// Stage 1: operand registers, stage 2: product register
reg     [size-1:0]  a;
reg     [size-1:0]  b;
wire    [N-1:0]     p;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        a       <= 'd0;
        b       <= 'd0;
        mul_out <= 'd0;
    end
    else begin
        a       <= mul_a;
        b       <= mul_b;
        mul_out <= p;
    end
end

generate
if (size == 4) begin : g4
    // active-low partial products nAB = ~(a[A] & b[B])
    wire n00 = ~(a[0] & b[0]);
    wire n01 = ~(a[0] & b[1]);
    wire n02 = ~(a[0] & b[2]);
    wire n03 = ~(a[0] & b[3]);
    wire n10 = ~(a[1] & b[0]);
    wire n11 = ~(a[1] & b[1]);
    wire n12 = ~(a[1] & b[2]);
    wire n13 = ~(a[1] & b[3]);
    wire n20 = ~(a[2] & b[0]);
    wire n21 = ~(a[2] & b[1]);
    wire n22 = ~(a[2] & b[2]);
    wire n23 = ~(a[2] & b[3]);
    wire n30 = ~(a[3] & b[0]);
    wire n31 = ~(a[3] & b[1]);
    wire n32 = ~(a[3] & b[2]);
    wire n33 = ~(a[3] & b[3]);

    wire p00 = ~n00;
    wire p11 = ~n11;
    wire p22 = ~n22;
    wire p33 = ~n33;

    // columns 0 and 1
    wire c   = ~(n00 | n11);
    wire cn  = ~c;
    wire x1  = ~(n01 & n10);
    wire p1n = ~(x1 & cn);

    // column 2 (its three addends are never all 1)
    wire q2  = ~(n11 | p00);
    wire x2  = ~(n20 & n02);
    wire k2n = ~(p00 & p22);
    wire g2n = ~(x2 & q2);
    wire c2  = ~(g2n & k2n);
    wire w2  = ~(x2 | q2);
    wire s2  = ~(w2 | c2);

    // column 3: d stays 1 when both c and c2 are 1, so that
    // u3 & d also covers the carry of c + c2
    wire en  = ~(p11 & p22);
    wire x3  = ~(n21 & n12);
    wire e3n = ~(p22 & q2);
    wire dn  = ~(x3 & e3n);
    wire u3n = ~(c | c2);
    wire y3  = ~(u3n | dn);
    wire w3  = ~(u3n & dn);
    wire y3n = ~y3;
    wire s3n = ~(w3 & y3n);
    wire v3  = ~(n30 & n03);
    wire k3n = ~(p00 & p33);
    wire d3n = ~(v3 & k3n);
    wire z3  = ~(s3n | d3n);
    wire r3n = ~(s3n & d3n);
    wire s3  = ~(z3 | ~r3n);
    wire c4n = ~(y3 | z3);

    // column 4
    wire f4  = ~(n22 | p11);
    wire x4  = ~(n31 & n13);
    wire k4n = ~(p11 & p33);
    wire g4n = ~(x4 & f4);
    wire c4a = ~(g4n & k4n);
    wire w4  = ~(x4 | f4);
    wire t4  = ~(w4 | c4a);
    wire u4  = ~(c4n & k3n);
    wire m4  = ~(c4n | k3n);
    wire y4n = ~(u4 & t4);
    wire c4b = ~(~m4 & y4n);
    wire v4  = ~(u4 | t4);
    wire s4  = ~(v4 | c4b);

    // column 5: same trick, d5 stays 1 when p11, p22 and p33 are all 1
    wire x5  = ~(n32 & n23);
    wire e5n = ~(p33 & f4);
    wire d5n = ~(x5 & e5n);
    wire u5n = ~(~en | c4a);
    wire y5  = ~(u5n | d5n);
    wire w5  = ~(u5n & d5n);
    wire y5n = ~y5;
    wire t5n = ~(w5 & y5n);
    wire h5  = ~(t5n | c4b);
    wire z5  = ~(t5n | h5);
    wire r5  = ~(c4b | h5);
    wire s5  = ~(z5 | r5);
    wire c6  = ~(y5n & ~z5);

    // columns 6 and 7
    wire k5n = ~(p22 & p33);
    wire f6  = ~(n33 | p22);
    wire z6n = ~(f6 & c6);
    wire r6  = ~(f6 | c6);
    wire s6  = ~(r6 | ~z6n);
    wire s7  = ~(k5n & z6n);

    assign p = {s7, s6, s5, s4, s3, s2, ~p1n, p00};
end
else begin : gn
    // four partial products are summed, as in the base architecture
    wire [N-1:0] ax = a;
    wire [N-1:0] bx = b;
    assign p = ax * (bx & 'd15);
end
endgenerate

endmodule
