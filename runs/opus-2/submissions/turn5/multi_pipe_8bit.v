`timescale 1ns/1ns

// Double-pumped 8x8 multiplier. One 8x4 array is used twice per clock: the low
// nibble of b while clk is high, the high nibble while clk is low. Internal
// registers use both clock edges, so internal paths have half a clock period.
// Inputs are sampled, and outputs change, on the rising edge only.

// Full adder core. v = nand and k = nor of the last XOR stage, so the sum
// (or its inverse) can be finished inside a flop.
module mp_fac(input a, input b, input c, output v, output k, output co);
    wire n1, p;
    assign n1 = ~(a & b);
    assign p  = ~(~(a & n1) & ~(b & n1));
    assign v  = ~(p & c);
    assign k  = ~(p | c);
    assign co = ~(n1 & v);
endmodule

// Radix-4 digit multiple; bit i is x[i] | g[i], bit 9 comes inverted
module mp_dig(
    input s1,
    input s2,
    input s3,
    input [7:0] a,
    input [8:1] tn,
    input t9,
    output d0n,
    output [8:1] x,
    output [8:1] g,
    output mn9
);
    wire s3n;
    assign s3n = ~s3;
    assign d0n = ~(s1 | s3);
    genvar i;
    generate
        for (i = 1; i < 8; i = i + 1) begin : g_m
            assign x[i] = ~(~(a[i] & s1) & ~(a[i-1] & s2));
            assign g[i] = ~(tn[i] | s3n);
        end
    endgenerate
    assign x[8] = a[7] & s2;
    assign g[8] = ~(tn[8] | s3n);
    assign mn9  = ~(t9 & s3);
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
   genvar i;

   // stage 1: operands, a is zero when idle
   reg [7:0] a1, b1;
   always @(posedge clk) begin
       if (!mul_en_in) a1 <= 8'd0; else a1 <= mul_a;
       b1 <= mul_b;
   end

   // phase: 1 after a rising edge, 0 after a falling edge
   reg t1, t2;
   wire ph, phn;
   always @(posedge clk or negedge rst_n)
       if (!rst_n) t1 <= 1'b0; else t1 <= ~t2;
   always @(negedge clk)
       t2 <= t1;
   assign ph  = t1 ^ t2;
   assign phn = ~ph;

   // stage 2: a, 3 * a (bits 8:1 inverted, bit 9 true), decoded digits of b
   reg [7:0] a2;
   reg [8:1] tn;
   reg t9;
   wire [8:3] c;
   wire [7:3] tv, tk;
   wire v01, k01, un, v2, k2, v8, k8;
   assign v01  = ~(a1[1] & a1[0]);
   assign k01  = ~(a1[1] | a1[0]);
   assign un   = ~(a1[1] & v01);
   assign v2   = ~(a1[2] & un);
   assign k2   = ~(a1[2] | un);
   assign c[3] = ~(v01 & ~(a1[1] & a1[2]));
   assign v8   = ~(a1[7] & c[8]);
   assign k8   = ~(a1[7] | c[8]);
   always @(posedge clk) begin
       a2 <= a1;
       if (!v01)   tn[1] <= 1'b1; else tn[1] <= k01;
       if (k2)     tn[2] <= 1'b0; else tn[2] <= v2;
       if (!v8)    tn[8] <= 1'b1; else tn[8] <= k8;
       if (!a1[7]) t9    <= 1'b0; else t9    <= c[8];
   end
   generate
       for (i = 3; i < 8; i = i + 1) begin : g_t
           mp_fac f(.a(a1[i]), .b(a1[i-1]), .c(c[i]),
                    .v(tv[i]), .k(tk[i]), .co(c[i+1]));
           always @(posedge clk)
               if (!tv[i]) tn[i] <= 1'b1; else tn[i] <= tk[i];
       end
   endgenerate

   reg [3:0] q1, q2, q3;
   generate
       for (i = 0; i < 4; i = i + 1) begin : g_s
           always @(posedge clk) begin
               if (b1[2*i+1]) q1[i] <= 1'b0; else q1[i] <= b1[2*i];
               if (b1[2*i])   q2[i] <= 1'b0; else q2[i] <= b1[2*i+1];
               if (!b1[2*i])  q3[i] <= 1'b0; else q3[i] <= b1[2*i+1];
           end
       end
   endgenerate

   // digits 0 and 1 in the first phase, digits 2 and 3 in the second
   wire [1:0] s1, s2, s3;
   generate
       for (i = 0; i < 2; i = i + 1) begin : g_x
           assign s1[i] = ~(~(q1[i] & ph) & ~(q1[i+2] & phn));
           assign s2[i] = ~(~(q2[i] & ph) & ~(q2[i+2] & phn));
           assign s3[i] = ~(~(q3[i] & ph) & ~(q3[i+2] & phn));
       end
   endgenerate

   wire [8:1] x0, g0, x1, g1;
   wire z0, z1, h0, h1;
   mp_dig d0(.s1(s1[0]), .s2(s2[0]), .s3(s3[0]), .a(a2), .tn(tn), .t9(t9),
             .d0n(z0), .x(x0), .g(g0), .mn9(h0));
   mp_dig d1(.s1(s1[1]), .s2(s2[1]), .s3(s3[1]), .a(a2), .tn(tn), .t9(t9),
             .d0n(z1), .x(x1), .g(g1), .mn9(h1));

   // shared row on inverted operands: a * nibble
   wire [9:2] ra, rb;
   wire [10:3] rc;
   wire [10:2] rv, rk;
   assign ra    = {h0, ~(x0[8:2] | g0[8:2])};
   assign rb    = {~(x1[7:1] | g1[7:1]), ~(a2[0] & ~z1)};
   assign rv[2] = ~(ra[2] & rb[2]);
   assign rk[2] = ~(ra[2] | rb[2]);
   assign rc[3] = ~rk[2];
   generate
       for (i = 3; i < 10; i = i + 1) begin : g_r
           mp_fac f(.a(ra[i]), .b(rb[i]), .c(rc[i]),
                    .v(rv[i]), .k(rk[i]), .co(rc[i+1]));
       end
   endgenerate
   wire r8n;
   assign r8n    = ~(x1[8] | g1[8]);
   assign rv[10] = ~(r8n & rc[10]);
   assign rk[10] = ~(r8n | rc[10]);

   // pl: low nibble product, falling edge. pm: high nibble product, rising edge
   reg [11:0] pl, pm;
   always @(negedge clk) begin
       if (z0)     pl[0]  <= 1'b0; else pl[0]  <= a2[0];
       if (g0[1])  pl[1]  <= 1'b1; else pl[1]  <= x0[1];
       if (rk[2])  pl[2]  <= 1'b0; else pl[2]  <= rv[2];
       if (rk[10]) pl[10] <= 1'b0; else pl[10] <= rv[10];
       if (!h1)    pl[11] <= 1'b1; else pl[11] <= rk[10];
   end
   always @(posedge clk) begin
       if (z0)     pm[0]  <= 1'b0; else pm[0]  <= a2[0];
       if (g0[1])  pm[1]  <= 1'b1; else pm[1]  <= x0[1];
       if (rk[2])  pm[2]  <= 1'b0; else pm[2]  <= rv[2];
       if (rk[10]) pm[10] <= 1'b0; else pm[10] <= rv[10];
       if (!h1)    pm[11] <= 1'b1; else pm[11] <= rk[10];
   end
   generate
       for (i = 3; i < 10; i = i + 1) begin : g_p
           always @(negedge clk)
               if (!rv[i]) pl[i] <= 1'b1; else pl[i] <= rk[i];
           always @(posedge clk)
               if (!rv[i]) pm[i] <= 1'b1; else pm[i] <= rk[i];
       end
   endgenerate

   // final sum: pl + 16 * pm, falling edge
   reg [15:0] product;
   wire [15:5] fc;
   wire [14:4] fv, fk;
   assign fv[4] = ~(pl[4] & pm[0]);
   assign fk[4] = ~(pl[4] | pm[0]);
   assign fc[5] = ~fv[4];
   generate
       for (i = 5; i < 12; i = i + 1) begin : g_f
           mp_fac f(.a(pl[i]), .b(pm[i-4]), .c(fc[i]),
                    .v(fv[i]), .k(fk[i]), .co(fc[i+1]));
       end
       for (i = 12; i < 15; i = i + 1) begin : g_h
           assign fv[i]   = ~(pm[i-4] & fc[i]);
           assign fk[i]   = ~(pm[i-4] | fc[i]);
           assign fc[i+1] = ~fv[i];
       end
       for (i = 4; i < 15; i = i + 1) begin : g_q
           always @(negedge clk)
               if (fk[i]) product[i] <= 1'b0; else product[i] <= fv[i];
       end
   endgenerate
   always @(negedge clk) begin
       product[3:0] <= pl[3:0];
       if (pm[11]) product[15] <= 1'b1; else product[15] <= fc[15];
   end

   // The output is already zero when idle, so it can hold. This also keeps
   // data left in the unreset pipeline from appearing after a reset.
   wire idle;
   assign idle = ~(en_q[2] | mul_en_out);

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
