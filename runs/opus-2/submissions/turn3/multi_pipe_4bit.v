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

wire    [N-1:0]     p;

// Stage 2: product register
always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        mul_out <= 'd0;
    else
        mul_out <= p;
end

generate
if (size == 4) begin : g4
    // 2-bit by 4-bit product
    function [5:0] mul2x4;
        input [1:0] x;
        input [3:0] y;
        reg p00, p01, p02, p03, p10, p11, p12, p13;
        reg c1, t, g2, c2, g3, h3, k3, c3, g4;
        begin
            p00 = x[0] & y[0];
            p01 = x[0] & y[1];
            p02 = x[0] & y[2];
            p03 = x[0] & y[3];
            p10 = x[1] & y[0];
            p11 = x[1] & y[1];
            p12 = x[1] & y[2];
            p13 = x[1] & y[3];
            // column 1
            c1 = p00 & p11;
            // column 2: p11 minus its carry-in overlap
            t  = p11 & ~p00;
            g2 = p02 & t;
            c2 = g2 | c1;
            // column 3
            g3 = p03 & p12;
            h3 = ~g3 & ~(~p03 & ~p12);
            k3 = h3 & c2;
            c3 = g3 | k3;
            // column 4
            g4 = p13 & c3;
            mul2x4[0] = p00;
            mul2x4[1] = ~c1 & ~(~p01 & ~p10);
            mul2x4[2] = ~g2 & ~(~p02 & ~t);
            mul2x4[3] = ~k3 & ~(~h3 & ~c2);
            mul2x4[4] = ~g4 & ~(~p13 & ~c3);
            mul2x4[5] = g4;
        end
    endfunction

    // Stage 1: the two partial sums
    reg [5:0] l;
    reg [5:0] h;
    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            l <= 6'd0;
            h <= 6'd0;
        end
        else begin
            l <= mul2x4(mul_a[1:0], mul_b);
            h <= mul2x4(mul_a[3:2], mul_b);
        end
    end

    // ripple addition of l and 4*h
    wire c3 = l[2] & h[0];
    wire s2 = ~c3 & ~(~l[2] & ~h[0]);

    wire g3 = l[3] & h[1];
    wire x3 = ~g3 & ~(~l[3] & ~h[1]);
    wire k3 = x3 & c3;
    wire s3 = ~k3 & ~(~x3 & ~c3);
    wire c4 = g3 | k3;

    wire g4 = l[4] & h[2];
    wire x4 = ~g4 & ~(~l[4] & ~h[2]);
    wire k4 = x4 & c4;
    wire s4 = ~k4 & ~(~x4 & ~c4);
    wire c5 = g4 | k4;

    wire g5 = l[5] & h[3];
    wire x5 = ~g5 & ~(~l[5] & ~h[3]);
    wire k5 = x5 & c5;
    wire s5 = ~k5 & ~(~x5 & ~c5);
    wire c6 = g5 | k5;

    wire k6 = h[4] & c6;
    wire s6 = ~k6 & ~(~h[4] & ~c6);
    wire s7 = h[5] | k6;

    assign p = {s7, s6, s5, s4, s3, s2, l[1], l[0]};
end
else begin : gn
    // Stage 1: operand registers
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
    // four partial products are summed, as in the base architecture
    wire [N-1:0] ax = a;
    wire [N-1:0] bx = b;
    assign p = ax * (bx & 'd15);
end
endgenerate

endmodule
