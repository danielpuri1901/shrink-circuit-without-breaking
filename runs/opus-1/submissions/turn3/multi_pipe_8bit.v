`timescale 1ns/1ns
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

   // Operand a travels inverted, operand b true.
   // A disabled slot carries a = 0, so its product is 0.
   reg [2:0] en_q;
   reg [7:0] x1, x2, xn;
   reg [7:0] y1, y2, y;
   wire [15:0] p;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         en_q       <= 3'd0;
         mul_en_out <= 1'b0;
         x1 <= 8'hff;
         x2 <= 8'hff;
         xn <= 8'hff;
         y1 <= 8'h00;
         y2 <= 8'h00;
         y  <= 8'h00;
         mul_out <= 'd0;
      end
      else begin
         en_q       <= {en_q[1:0], mul_en_in};
         mul_en_out <= en_q[2];
         x1 <= ~(mul_a & {8{mul_en_in}});
         x2 <= x1;
         xn <= x2;
         y1 <= mul_b;
         y2 <= y1;
         y  <= y2;
         mul_out <= p;
      end

   // The column adders work on inverted bits (a full adder is self-dual).

   // full adder: inverted in, inverted {carry, sum} out
   function [1:0] fa(input a, input b, input c);
      reg n1, h, n4;
      begin
         n1 = ~(a & b);
         h  = ~(~(a & n1) & ~(b & n1));
         n4 = ~(h & c);
         fa = {~(n1 & n4), ~(~(h & n4) & ~(c & n4))};
      end
   endfunction

   // full adder: inverted in, inverted carry and true sum out
   function [1:0] fp(input a, input b, input c);
      reg n1, h, n4;
      begin
         n1 = ~(a & b);
         h  = ~(~(a & n1) & ~(b & n1));
         n4 = ~(h & c);
         fp = {~(n1 & n4), ~(n4 & ~(~(h | c)))};
      end
   endfunction

   // half adder: inverted in, true {carry, sum} out
   function [1:0] hp(input a, input b);
      reg g;
      begin
         g  = ~(a | b);
         hp = {g, ~(g | ~(~(a & b)))};
      end
   endfunction

   // Shared sum a + b; row j selects 0, a, b or a + b (low j bits).
   wire [7:0] s;
   wire [7:0] cn;       // inverted carries of a + b
   wire [7:0] A, Bn;
   wire [63:0] T;       // inverted row bits
   wire sx0;

   assign sx0   = ~(xn[0] | y[0]);
   assign p[0]  = ~(xn[0] | sx0);
   assign cn[0] = 1'b1;
   assign cn[1] = ~p[0];
   assign s[0]  = ~(~(xn[0] & y[0]) & ~sx0);
   assign s[7]  = 1'b0;
   assign A[0]  = 1'b0;
   assign Bn[0] = 1'b1;
   assign T[7:0] = 8'hff;

   genvar i, j;
   generate
      for (j = 1; j < 8; j = j + 1) begin : row
         wire sx, sy, t, tn;
         assign sx = ~(xn[j] | y[j]);    // only a[j] set: take b
         assign sy = ~(xn[j] & y[j]);    // low when only b[j] set: take a
         assign t  = ~(xn[j] | sx);      // both set: take a + b
         assign tn = ~t;
         assign A[j]  = ~(tn | cn[j]);
         assign Bn[j] = ~(t & cn[j]);
         if (j < 7) begin : add
            wire hn, u;
            assign hn = ~(sx | ~sy);
            assign u  = ~(hn | cn[j]);
            assign s[j]    = ~(u | ~(~(hn & cn[j])));
            assign cn[j+1] = ~(t | u);
         end
         for (i = 0; i < 8; i = i + 1) begin : col
            if (i >= j) begin : none
               assign T[j*8+i] = 1'b1;
            end
            else if (j == 1) begin : first
               assign T[j*8+i] = ~p[1];
            end
            else begin : sel
               assign T[j*8+i] = ~(~(xn[i] | sy) | ~(~(y[i] & sx) & ~(t & s[i])));
            end
         end
      end
   endgenerate

   assign p[1] = ~(~(~(xn[1] | ~y[0]) | ~(xn[0] | ~y[1])) | A[1]);

   // Column compression. g* is the true carry of B[j] + z; it is never set
   // with A[j]. The c*, u* and z* bits are inverted.
   wire g1, g2, g3, g4, g5, g6, g7;
   wire z4, z6, z8, z10, z12;
   wire c3, c4, c5a, c5b, c6a, c6b, c7a, c7b, c7c, c8a, c8b, c8c;
   wire c9a, c9b, c9c, c10a, c10b, c11a, c11b, c12, c13;
   wire u5, u6, u7a, u7b, u8a, u8b, u9a, u9b, u10, u11;

   assign {g1, p[2]} = hp(Bn[1], T[16]);

   assign {c3, p[3]} = fp(T[17], T[24], ~(A[1] | g1));

   assign {c4, z4}   = fa(T[25], T[32], c3);
   assign {g2, p[4]} = hp(Bn[2], z4);

   assign {c5a, u5}   = fa(T[26], T[33], T[40]);
   assign {c5b, p[5]} = fp(u5, c4, ~(A[2] | g2));

   assign {c6a, u6}  = fa(T[34], T[41], T[48]);
   assign {c6b, z6}  = fa(u6, c5a, c5b);
   assign {g3, p[6]} = hp(Bn[3], z6);

   assign {c7a, u7a}  = fa(T[35], T[42], T[49]);
   assign {c7b, u7b}  = fa(T[56], c6a, u7a);
   assign {c7c, p[7]} = fp(u7b, c6b, ~(A[3] | g3));

   assign {c8a, u8a} = fa(T[43], T[50], T[57]);
   assign {c8b, u8b} = fa(c7a, c7b, c7c);
   assign c8c = ~(~(u8a | u8b));
   assign z8  = ~(~(u8a & u8b) & c8c);
   assign {g4, p[8]} = hp(Bn[4], z8);

   assign {c9a, u9a}  = fa(T[44], T[51], T[58]);
   assign {c9b, u9b}  = fa(u9a, c8a, c8b);
   assign {c9c, p[9]} = fp(u9b, c8c, ~(A[4] | g4));

   assign {c10a, u10} = fa(T[52], T[59], c9a);
   assign {c10b, z10} = fa(u10, c9b, c9c);
   assign {g5, p[10]} = hp(Bn[5], z10);

   assign {c11a, u11}   = fa(T[53], T[60], c10a);
   assign {c11b, p[11]} = fp(u11, c10b, ~(A[5] | g5));

   assign {c12, z12}  = fa(T[61], c11a, c11b);
   assign {g6, p[12]} = hp(Bn[6], z12);

   assign {c13, p[13]} = fp(T[62], c12, ~(A[6] | g6));

   assign {g7, p[14]} = hp(Bn[7], c13);
   assign p[15] = A[7] | g7;

endmodule
