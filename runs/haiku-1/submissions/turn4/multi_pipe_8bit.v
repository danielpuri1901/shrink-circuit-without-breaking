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

   reg [2:0] en_pipe;
   reg [size-1:0] a_reg;
   reg [size-1:0] b_reg;
   reg [size*2-1:0] prod_reg;
   reg [size*2-1:0] sum_reg;

   wire [size*2-1:0] prod_comb;

   // Carry-save array multiplier
   reg [63:0] pp;
   reg [63:0] SS;
   reg [63:0] CC;
   reg [15:0] P;
   reg cy_r;
   reg xb;
   reg yb;
   integer i, j, m;

   always @* begin
      for (i = 0; i < 8; i = i + 1)
         for (j = 0; j < 8; j = j + 1)
            pp[i*8+j] = a_reg[j] & b_reg[i];

      for (j = 0; j < 8; j = j + 1) begin
         SS[j] = pp[j];
         CC[j] = 1'b0;
      end

      for (i = 1; i < 8; i = i + 1) begin
         for (j = 0; j < 8; j = j + 1) begin
            SS[i*8+j] = pp[i*8+j]
                      ^ ((j < 7) ? SS[(i-1)*8+j+1] : 1'b0)
                      ^ CC[(i-1)*8+j];
            CC[i*8+j] = (pp[i*8+j] & ((j < 7) ? SS[(i-1)*8+j+1] : 1'b0))
                      | (CC[(i-1)*8+j] & (pp[i*8+j] ^ ((j < 7) ? SS[(i-1)*8+j+1] : 1'b0)));
         end
      end

      for (i = 0; i < 8; i = i + 1)
         P[i] = SS[i*8];

      cy_r = 1'b0;
      for (m = 8; m < 15; m = m + 1) begin
         xb = SS[49+m];
         yb = CC[48+m];
         P[m] = xb ^ yb ^ cy_r;
         cy_r = (xb & yb) | (cy_r & (xb ^ yb));
      end
      P[15] = CC[63] ^ cy_r;
   end

   assign prod_comb = P;

   always @(posedge clk or negedge rst_n)
       if (!rst_n) begin
          en_pipe    <= 'd0;
          mul_en_out <= 'd0;
          a_reg      <= 'd0;
          b_reg      <= 'd0;
          prod_reg   <= 'd0;
          sum_reg    <= 'd0;
          mul_out    <= 'd0;
       end
       else begin
          en_pipe    <= {en_pipe[1:0], mul_en_in};
          mul_en_out <= en_pipe[2];
          a_reg      <= mul_a;
          b_reg      <= mul_en_in ? mul_b : 'd0;
          prod_reg   <= prod_comb;
          sum_reg    <= prod_reg;
          mul_out    <= sum_reg;
       end

endmodule
