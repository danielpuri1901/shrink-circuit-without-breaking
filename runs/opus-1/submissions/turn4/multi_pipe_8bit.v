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

   // Operands travel inverted, except bit 7 of b, which travels true: it only
   // drives the row 7 select logic, so it needs no inverter at the input.
   // A disabled slot carries a = 0, so its product is 0.
   reg [2:0] en_q;
   reg [7:0] x1, x2, xn;
   reg [7:0] y1, y2, yq;
   wire [7:0] yn;
   wire [15:0] p;

   assign yn = {~yq[7], yq[6:0]};

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         en_q       <= 3'd0;
         mul_en_out <= 1'b0;
         x1 <= 8'hff;
         x2 <= 8'hff;
         xn <= 8'hff;
         y1 <= 8'h7f;
         y2 <= 8'h7f;
         yq <= 8'h7f;
         mul_out <= 'd0;
      end
      else begin
         en_q       <= {en_q[1:0], mul_en_in};
         mul_en_out <= en_q[2];
         x1 <= ~(mul_a & {8{mul_en_in}});
         x2 <= x1;
         xn <= x2;
         y1 <= {mul_b[7], ~mul_b[6:0]};
         y2 <= y1;
         yq <= y2;
         mul_out <= p;
      end

   // full adder, {carry, sum}
   function [1:0] fa(input a, input b, input c);
      reg n1, h, n4;
      begin
         n1 = ~(a & b);
         h  = ~(~(a & n1) & ~(b & n1));
         n4 = ~(h & c);
         fa = {~(n1 & n4), ~(~(h & n4) & ~(c & n4))};
      end
   endfunction

   // half adder, {carry, sum}
   function [1:0] ha(input a, input b);
      reg g;
      begin
         g  = ~(~(a & b));
         ha = {g, ~(~(a | b) | g)};
      end
   endfunction

   // Shared sum x + y; row j selects 0, x, y or x + y (low j bits).
   wire [7:0] s;
   wire [7:0] cn;
   wire [7:0] A, B;
   wire [63:0] T;

   assign p[0]  = ~(xn[0] | yn[0]);
   assign cn[0] = 1'b1;
   assign cn[1] = ~p[0];
   assign s[0]  = ~(p[0] | (xn[0] & yn[0]));
   assign s[7]  = 1'b0;
   assign A[0]  = 1'b0;
   assign B[0]  = 1'b0;
   assign T[7:0] = 8'd0;

   genvar i, j;
   generate
      for (j = 1; j < 8; j = j + 1) begin : row
         wire k, s1, s2, t, tn;
         assign k  = ~(xn[j] & yn[j]);
         assign s1 = ~(yn[j] & k);
         assign s2 = ~(xn[j] & k);
         assign t  = ~(xn[j] | yn[j]);
         assign tn = ~t;
         assign A[j] = ~(tn | cn[j]);
         assign B[j] = ~(tn | A[j]);
         if (j < 7) begin : add
            wire h, m;
            assign h = ~(s1 & s2);
            assign m = ~(h & cn[j]);
            assign s[j]    = ~(m & (h | cn[j]));
            assign cn[j+1] = ~(k & m);
         end
         for (i = 0; i < 8; i = i + 1) begin : col
            if (i >= j) begin : none
               assign T[j*8+i] = 1'b0;
            end
            else if (j == 1) begin : first
               assign T[j*8+i] = ~(~(~(xn[1] | yn[0]) | ~(yn[1] | xn[0])) | A[1]);
            end
            else begin : sel
               assign T[j*8+i] = ~(~(~(yn[i] | s1) | ~(xn[i] | s2)) & ~(t & s[i]));
            end
         end
      end
   endgenerate

   // Column compression. g* is the carry of B[j] + z; it is never set with A[j].
   wire g1, g2, g3, g4, g5, g6, g7;
   wire z4, z6, z8, z10, z12;
   wire c3, c4, c5a, c5b, c6a, c6b, c7a, c7b, c7c, c8a, c8b, c8c;
   wire c9a, c9b, c9c, c10a, c10b, c11a, c11b, c12, c13;
   wire u5, u6, u7a, u7b, u8a, u8b, u9a, u9b, u10, u11;

   assign p[1] = T[8];

   assign {g1, p[2]} = ha(B[1], T[16]);

   assign {c3, p[3]} = fa(T[17], T[24], A[1] | g1);

   assign {c4, z4}   = fa(T[25], T[32], c3);
   assign {g2, p[4]} = ha(B[2], z4);

   assign {c5a, u5}   = fa(T[26], T[33], T[40]);
   assign {c5b, p[5]} = fa(u5, c4, A[2] | g2);

   assign {c6a, u6}  = fa(T[34], T[41], T[48]);
   assign {c6b, z6}  = fa(u6, c5a, c5b);
   assign {g3, p[6]} = ha(B[3], z6);

   assign {c7a, u7a}  = fa(T[35], T[42], T[49]);
   assign {c7b, u7b}  = fa(T[56], c6a, u7a);
   assign {c7c, p[7]} = fa(u7b, c6b, A[3] | g3);

   assign {c8a, u8a} = fa(T[43], T[50], T[57]);
   assign {c8b, u8b} = fa(c7a, c7b, c7c);
   assign {c8c, z8}  = ha(u8a, u8b);
   assign {g4, p[8]} = ha(B[4], z8);

   assign {c9a, u9a}  = fa(T[44], T[51], T[58]);
   assign {c9b, u9b}  = fa(u9a, c8a, c8b);
   assign {c9c, p[9]} = fa(u9b, c8c, A[4] | g4);

   assign {c10a, u10} = fa(T[52], T[59], c9a);
   assign {c10b, z10} = fa(u10, c9b, c9c);
   assign {g5, p[10]} = ha(B[5], z10);

   assign {c11a, u11}   = fa(T[53], T[60], c10a);
   assign {c11b, p[11]} = fa(u11, c10b, A[5] | g5);

   assign {c12, z12}  = fa(T[61], c11a, c11b);
   assign {g6, p[12]} = ha(B[6], z12);

   assign {c13, p[13]} = fa(T[62], c12, A[6] | g6);

   assign {g7, p[14]} = ha(B[7], c13);
   assign p[15] = A[7] | g7;

endmodule
