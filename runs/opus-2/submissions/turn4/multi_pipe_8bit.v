`timescale 1ns/1ns

// Full adder in shared-NAND form (self-dual: inverted in, inverted out)
module mp_fa(input a, input b, input c, output s, output co);
    wire n1, p, n2;
    assign n1 = ~(a & b);
    assign p  = ~(~(a & n1) & ~(b & n1));
    assign n2 = ~(p & c);
    assign s  = ~(~(p & n2) & ~(c & n2));
    assign co = ~(n1 & n2);
endmodule

// Full adder with registered sum, the last XOR is absorbed in the flop
module mp_far(input clk, input a, input b, input c, output reg s, output co);
    wire n1, p, n2, r;
    assign n1 = ~(a & b);
    assign p  = ~(~(a & n1) & ~(b & n1));
    assign n2 = ~(p & c);
    assign r  = ~(p | c);
    assign co = ~(n1 & n2);
    always @(posedge clk)
        if (r) s <= 1'b0; else s <= n2;
endmodule

// Same, inverted inputs and carry, true registered sum
module mp_farn(input clk, input a, input b, input c, output reg s, output co);
    wire n1, p, n2, r;
    assign n1 = ~(a & b);
    assign p  = ~(~(a & n1) & ~(b & n1));
    assign n2 = ~(p & c);
    assign r  = ~(p | c);
    assign co = ~(n1 & n2);
    always @(posedge clk)
        if (!n2) s <= 1'b1; else s <= r;
endmodule

// Radix-4 digit select, active low
module mp_sel(input [1:0] d, output sn1, output sn2, output sn3);
    assign sn3 = ~(d[0] & d[1]);
    assign sn1 = ~(d[0] & sn3);
    assign sn2 = ~(d[1] & sn3);
endmodule

// Digit multiple, one register stage; multiple bit i is x[i] | g[i]
module mp_dig_lo(
    input clk,
    input [1:0] d,
    input [7:0] an,
    input [8:1] tn,
    input t9,
    output reg q0,
    output reg q0n,
    output [8:1] x,
    output reg [8:1] g,
    output reg m9n
);
    wire sn1, sn2, sn3, s3;
    mp_sel s(.d(d), .sn1(sn1), .sn2(sn2), .sn3(sn3));
    assign s3 = ~sn3;
    always @(posedge clk) begin
        if (an[0]) q0  <= 1'b0; else q0  <= d[0];
        if (!d[0]) q0n <= 1'b1; else q0n <= an[0];
        if (!t9)   m9n <= 1'b1; else m9n <= sn3;
    end
    genvar i;
    generate
        for (i = 1; i < 8; i = i + 1) begin : g_m
            reg n1, n2;
            always @(posedge clk) begin
                if (an[i])   n1 <= 1'b1; else n1 <= sn1;
                if (an[i-1]) n2 <= 1'b1; else n2 <= sn2;
                if (tn[i])   g[i] <= 1'b0; else g[i] <= s3;
            end
            assign x[i] = ~(n1 & n2);
        end
    endgenerate
    reg n2h;
    always @(posedge clk) begin
        if (an[7]) n2h  <= 1'b1; else n2h  <= sn2;
        if (tn[8]) g[8] <= 1'b0; else g[8] <= s3;
    end
    assign x[8] = ~n2h;
endmodule

// Digit multiple, two register stages; bits 0, 8 and 9 come inverted
module mp_dig_hi(
    input clk,
    input [1:0] d,
    input [7:0] an,
    input [8:1] tn,
    input t9,
    output reg m0n,
    output reg [7:1] m,
    output reg m8n,
    output reg m9n
);
    wire sn1, sn2, sn3;
    mp_sel s(.d(d), .sn1(sn1), .sn2(sn2), .sn3(sn3));
    reg q0n, h9n, n2h, g3h;
    always @(posedge clk) begin
        if (!d[0]) q0n <= 1'b1; else q0n <= an[0];
        if (!t9)   h9n <= 1'b1; else h9n <= sn3;
        if (an[7]) n2h <= 1'b1; else n2h <= sn2;
        if (tn[8]) g3h <= 1'b1; else g3h <= sn3;
        m0n <= q0n;
        m9n <= h9n;
        if (!n2h)  m8n <= 1'b0; else m8n <= g3h;
    end
    genvar i;
    generate
        for (i = 1; i < 8; i = i + 1) begin : g_m
            reg n1, n2, g3;
            always @(posedge clk) begin
                if (an[i])   n1 <= 1'b1; else n1 <= sn1;
                if (an[i-1]) n2 <= 1'b1; else n2 <= sn2;
                if (tn[i])   g3 <= 1'b1; else g3 <= sn3;
                if (!g3)     m[i] <= 1'b1; else m[i] <= ~(n1 & n2);
            end
        end
    endgenerate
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

   wire [7:0] b;
   assign b = mul_b;

   // The operands pass through logic before their first flop. If the inputs
   // change in the same time step as the clock edge, a directly sampled enable
   // could be seen one cycle before its data. This even inverter chain keeps
   // the enable from overtaking the data in simulation; synthesis removes it.
   wire e1, e2, e3, e4, e5, e6;
   assign e1 = ~mul_en_in;
   assign e2 = ~e1;
   assign e3 = ~e2;
   assign e4 = ~e3;
   assign e5 = ~e4;
   assign e6 = ~e5;

   // inverted operand a, zero operand when idle
   wire [7:0] an;
   assign an = ~(mul_a & {8{mul_en_in}});

   // 3 * a, bits 8:1 inverted, bit 9 true
   wire [8:1] tn;
   wire [8:3] cn;
   wire t9, g01, u, q;
   assign g01   = ~(an[1] | an[0]);
   assign u     = ~(an[1] | g01);
   assign tn[1] = ~(u | ~(an[0] | g01));
   assign q     = ~(an[2] & u);
   assign tn[2] = ~(~(an[2] & q) & ~(u & q));
   assign cn[3] = ~(~(an[1] | an[2]) | g01);
   generate
       for (i = 3; i < 8; i = i + 1) begin : g_t
           mp_fa f(.a(an[i]), .b(an[i-1]), .c(cn[i]), .s(tn[i]), .co(cn[i+1]));
       end
   endgenerate
   assign t9    = ~(an[7] | cn[8]);
   assign tn[8] = ~(~(an[7] | t9) | ~(cn[8] | t9));

   // digits 0 and 1: one stage, then merged into row 1
   wire [8:1] x0, g0, x1, g1, mn0, mn1;
   wire q0, q0n, q1, q1n, h0n, h1n;
   mp_dig_lo d0(.clk(clk), .d(b[1:0]), .an(an), .tn(tn), .t9(t9),
                .q0(q0), .q0n(q0n), .x(x0), .g(g0), .m9n(h0n));
   mp_dig_lo d1(.clk(clk), .d(b[3:2]), .an(an), .tn(tn), .t9(t9),
                .q0(q1), .q0n(q1n), .x(x1), .g(g1), .m9n(h1n));
   assign mn0 = ~(x0 | g0);
   assign mn1 = ~(x1 | g1);

   // digits 2 and 3: two stages
   wire [7:1] m2, m3;
   wire m2z, m2h, m2t, m3z, m3h, m3t;
   mp_dig_hi d2(.clk(clk), .d(b[5:4]), .an(an), .tn(tn), .t9(t9),
                .m0n(m2z), .m(m2), .m8n(m2h), .m9n(m2t));
   mp_dig_hi d3(.clk(clk), .d(b[7:6]), .an(an), .tn(tn), .t9(t9),
                .m0n(m3z), .m(m3), .m8n(m3h), .m9n(m3t));

   // row 1 on inverted operands, registered in stage 2
   wire [7:0] xa;
   wire [8:1] ca;
   wire ka, va, ka9, va8;
   wire [7:1] y1m;
   reg y1_0, y1_8, y1_9;
   reg [1:0] lo;
   assign xa    = {h0n, mn0[8:2]};
   assign ka    = ~(xa[0] | q1n);
   assign va    = ~(xa[0] & q1n);
   assign ca[1] = ~ka;
   generate
       for (i = 1; i < 8; i = i + 1) begin : g_r1
           mp_farn f(.clk(clk), .a(xa[i]), .b(mn1[i]), .c(ca[i]), .s(y1m[i]), .co(ca[i+1]));
       end
   endgenerate
   assign ka9 = ~(mn1[8] | ca[8]);
   assign va8 = ~(mn1[8] & ca[8]);
   always @(posedge clk) begin
       lo[0] <= q0;
       if (g0[1]) lo[1] <= 1'b1; else lo[1] <= x0[1];
       if (ka)    y1_0  <= 1'b0; else y1_0  <= va;
       if (ka9)   y1_8  <= 1'b0; else y1_8  <= va8;
       if (!h1n)  y1_9  <= 1'b1; else y1_9  <= ka9;
   end

   // row 2, the two low sums are registered in stage 3
   wire [7:0] xb;
   wire [8:1] cb;
   wire [9:2] y2;
   wire kb, vb, kb8, cb9;
   wire p5;
   reg p4;
   assign xb    = {y1_9, y1_8, y1m[7:2]};
   assign kb    = ~(xb[0] | m2z);
   assign vb    = ~(xb[0] & m2z);
   assign cb[1] = ~(m2z | kb);
   always @(posedge clk)
       if (!vb) p4 <= 1'b1; else p4 <= kb;
   mp_far fb1(.clk(clk), .a(xb[1]), .b(m2[1]), .c(cb[1]), .s(p5), .co(cb[2]));
   generate
       for (i = 2; i < 8; i = i + 1) begin : g_r2
           mp_fa f(.a(xb[i]), .b(m2[i]), .c(cb[i]), .s(y2[i]), .co(cb[i+1]));
       end
   endgenerate
   assign kb8   = ~(m2h | cb[8]);
   assign cb9   = ~(m2h | kb8);
   assign y2[8] = ~(cb9 | ~(cb[8] | kb8));
   assign y2[9] = ~(m2t & ~cb9);

   // row 3, all sums are registered in stage 3
   wire [8:1] cc;
   wire [7:1] y3m;
   wire kc, vc, kc8, vc8, cc9;
   reg y3_0, y3_8, y3_9;
   assign kc    = ~(y2[2] | m3z);
   assign vc    = ~(y2[2] & m3z);
   assign cc[1] = ~(m3z | kc);
   generate
       for (i = 1; i < 8; i = i + 1) begin : g_r3
           mp_far f(.clk(clk), .a(y2[i+2]), .b(m3[i]), .c(cc[i]), .s(y3m[i]), .co(cc[i+1]));
       end
   endgenerate
   assign kc8 = ~(m3h | cc[8]);
   assign vc8 = ~(m3h & cc[8]);
   assign cc9 = ~(m3h | kc8);
   reg [3:0] plo;
   always @(posedge clk) begin
       plo <= {y1m[1], y1_0, lo};
       if (!vc)  y3_0 <= 1'b1; else y3_0 <= kc;
       if (!vc8) y3_8 <= 1'b1; else y3_8 <= kc8;
       if (!m3t) y3_9 <= 1'b1; else y3_9 <= cc9;
   end

   wire [15:0] product;
   assign product = {y3_9, y3_8, y3m, y3_0, p5, p4, plo};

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
           en_q       <= {en_q[1:0], e6};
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
