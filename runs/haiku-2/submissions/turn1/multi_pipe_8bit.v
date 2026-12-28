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

   // valid pipeline (4 stages)
   reg [2:0] mul_en_out_reg;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         mul_en_out_reg <= 'd0;
         mul_en_out     <= 'd0;
      end
      else begin
         mul_en_out_reg <= {mul_en_out_reg[1:0], mul_en_in};
         mul_en_out     <= mul_en_out_reg[2];
      end

   // input stage: gating mul_a alone zeroes the product when mul_en_in is low
   reg [size-1:0] mul_a_reg;
   reg [size-1:0] mul_b_reg;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         mul_a_reg <= 'd0;
         mul_b_reg <= 'd0;
      end
      else begin
         mul_a_reg <= mul_en_in ? mul_a : 'd0;
         mul_b_reg <= mul_b;
      end

   // combinational array multiplier (shift-add with ripple rows)
   reg [size-1:0] pacc;
   reg [size-1:0] pl;
   reg [size-1:0] py;
   reg [size-1:0] ps;
   reg            pc;
   reg [2*size-1:0] prod;
   integer i, j;

   always @* begin
      pacc = 'd0;
      pl   = 'd0;
      for (i = 0; i < size; i = i + 1) begin
         py = mul_a_reg & {size{mul_b_reg[i]}};
         pc = 1'b0;
         for (j = 0; j < size; j = j + 1) begin
            ps[j] = pacc[j] ^ py[j] ^ pc;
            pc    = (pacc[j] & py[j]) | (pc & (pacc[j] ^ py[j]));
         end
         pl[i] = ps[0];
         pacc  = {pc, ps[size-1:1]};
      end
      prod = {pacc, pl};
   end

   // output pipeline
   reg [2*size-1:0] mul_prod_reg;
   reg [2*size-1:0] mul_out_reg;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         mul_prod_reg <= 'd0;
         mul_out_reg  <= 'd0;
         mul_out      <= 'd0;
      end
      else begin
         mul_prod_reg <= prod;
         mul_out_reg  <= mul_prod_reg;
         mul_out      <= mul_out_reg;
      end

endmodule
