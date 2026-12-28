`timescale 1ns/1ns

// Full adder in shared-NAND form
module mp_fa(input a, input b, input c, output s, output co);
    wire n1, p, n2;
    assign n1 = ~(a & b);
    assign p  = ~(~(a & n1) & ~(b & n1));
    assign n2 = ~(p & c);
    assign s  = ~(~(p & n2) & ~(c & n2));
    assign co = ~(n1 & n2);
endmodule

// Half adder with inverted carry
module mp_han(input a, input b, output s, output cn);
    assign cn = ~(a & b);
    assign s  = ~(~(a & cn) & ~(b & cn));
endmodule

// Radix-4 digit multiple, m = d * a, three register stages.
// The AND/OR terms are absorbed in synchronous set/reset flops.
// The digit is registered here, a and t come from the first stage outside.
module mp_digit(
    input clk,
    input [1:0] d,
    input [7:0] a,
    input [8:1] t,
    input tn9,
    output reg [8:0] m,
    output reg m9,
    output reg m9n
);
    // stage 1: decoded digit
    reg sn1, sn2, s3, d0;
    always @(posedge clk) begin
        d0 <= d[0];
        if (!d[0]) sn1 <= 1'b1; else sn1 <= d[1];
        if (!d[1]) sn2 <= 1'b1; else sn2 <= d[0];
        if (!d[0]) s3  <= 1'b0; else s3  <= d[1];
    end

    // stage 2: gated multiples, stage 3: merged multiple
    reg q0, q9, q9n;
    always @(posedge clk) begin
        if (!a[0]) q0  <= 1'b0; else q0  <= d0;
        if (tn9)   q9  <= 1'b0; else q9  <= s3;
        if (!s3)   q9n <= 1'b1; else q9n <= tn9;
        m[0] <= q0;
        m9   <= q9;
        m9n  <= q9n;
    end

    genvar i;
    generate
        for (i = 1; i < 8; i = i + 1) begin : g_m
            reg n1, n2, g3;
            always @(posedge clk) begin
                if (!a[i])   n1 <= 1'b1; else n1 <= sn1;
                if (!a[i-1]) n2 <= 1'b1; else n2 <= sn2;
                if (!s3)     g3 <= 1'b0; else g3 <= t[i];
                if (g3)      m[i] <= 1'b1; else m[i] <= ~(n1 & n2);
            end
        end
    endgenerate

    reg n2h, g3h;
    always @(posedge clk) begin
        if (!a[7]) n2h <= 1'b1; else n2h <= sn2;
        if (!s3)   g3h <= 1'b0; else g3h <= t[8];
        if (!n2h)  m[8] <= 1'b1; else m[8] <= g3h;
    end
endmodule

// y = x + m, the result always fits in 10 bits; m bit 9 comes inverted
module mp_row(input [7:0] x, input [8:0] m, input m9n, output [9:0] y);
    wire [8:1] c;
    wire cn1, cn9;
    mp_han h0(.a(x[0]), .b(m[0]), .s(y[0]), .cn(cn1));
    assign c[1] = ~cn1;
    genvar i;
    generate
        for (i = 1; i < 8; i = i + 1) begin : g_r
            mp_fa f(.a(x[i]), .b(m[i]), .c(c[i]), .s(y[i]), .co(c[i+1]));
        end
    endgenerate
    mp_han h8(.a(m[8]), .b(c[8]), .s(y[8]), .cn(cn9));
    assign y[9] = ~(m9n & cn9);
endmodule

module multi_pipe_8bit#(
    parameter size = 8
)(
          clk,
          rst_n,
          mul_a,
          mul_b,
          mul_en_in,

          mul_en_out,
          mul_out
);

   input clk;
   input rst_n;
   input mul_en_in;
   input [size-1:0] mul_a;
   input [size-1:0] mul_b;

   output reg mul_en_out;
   output reg [size*2-1:0] mul_out;

   reg [2:0] en_q;

   // operand a, cleared when idle
   reg [7:0] a;
   always @(posedge clk)
       if (!mul_en_in) a <= 8'h00;
       else            a <= mul_a;

   wire [7:0] b;
   assign b = mul_b;

   // t = 3 * a
   wire [8:1] t;
   wire [8:3] c;
   wire tn9;
   wire n01, u, q;
   assign n01  = ~(a[1] & a[0]);
   assign u    = ~(a[1] & n01);
   assign t[1] = ~(u & ~(a[0] & n01));
   assign q    = ~(a[2] | u);
   assign t[2] = ~(~(a[2] | q) | ~(u | q));
   assign c[3] = ~(~(a[1] & a[2]) & n01);
   genvar i;
   generate
       for (i = 3; i < 8; i = i + 1) begin : g_t
           mp_fa f(.a(a[i]), .b(a[i-1]), .c(c[i]), .s(t[i]), .co(c[i+1]));
       end
   endgenerate
   mp_han ht(.a(a[7]), .b(c[8]), .s(t[8]), .cn(tn9));

   wire [8:0] m0, m1, m2, m3;
   wire h0, h1, h2, h3;
   wire k0, k1, k2, k3;
   mp_digit d0(.clk(clk), .d(b[1:0]), .a(a), .t(t), .tn9(tn9), .m(m0), .m9(h0), .m9n(k0));
   mp_digit d1(.clk(clk), .d(b[3:2]), .a(a), .t(t), .tn9(tn9), .m(m1), .m9(h1), .m9n(k1));
   mp_digit d2(.clk(clk), .d(b[5:4]), .a(a), .t(t), .tn9(tn9), .m(m2), .m9(h2), .m9n(k2));
   mp_digit d3(.clk(clk), .d(b[7:6]), .a(a), .t(t), .tn9(tn9), .m(m3), .m9(h3), .m9n(k3));

   wire [9:0] y1, y2, y3;
   mp_row r1(.x({h0, m0[8:2]}), .m(m1), .m9n(k1), .y(y1));
   mp_row r2(.x(y1[9:2]), .m(m2), .m9n(k2), .y(y2));
   mp_row r3(.x(y2[9:2]), .m(m3), .m9n(k3), .y(y3));

   wire [15:0] product;
   assign product = {y3, y2[1:0], y1[1:0], m0[1:0]};

   // The output is already zero when idle, so it can hold. This also keeps
   // data left in the unreset pipeline from appearing after a reset.
   wire idle;
   assign idle = ~en_q[2] & ~mul_en_out;

   always @(posedge clk or negedge rst_n)
       if (!rst_n) begin
           en_q       <= 3'b000;
           mul_en_out <= 1'b0;
       end
       else begin
           en_q       <= {en_q[1:0], mul_en_in};
           mul_en_out <= en_q[2];
       end

   always @(posedge clk or negedge rst_n)
       if (!rst_n)
           mul_out <= 'd0;
       else if (idle)
           mul_out <= mul_out;
       else
           mul_out <= product;

endmodule
