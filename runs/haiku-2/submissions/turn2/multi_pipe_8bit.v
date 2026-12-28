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

   // valid pipeline
   reg [2:0] mul_en_out_reg;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         mul_en_out_reg <= 3'd0;
         mul_en_out     <= 1'b0;
      end
      else begin
         mul_en_out_reg <= {mul_en_out_reg[1:0], mul_en_in};
         mul_en_out     <= mul_en_out_reg[2];
      end

   // input stage: gating mul_a alone zeroes the product when mul_en_in is low
   reg [7:0] mul_a_reg;
   reg [7:0] mul_b_reg;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         mul_a_reg <= 8'd0;
         mul_b_reg <= 8'd0;
      end
      else begin
         mul_a_reg <= mul_en_in ? mul_a : 8'd0;
         mul_b_reg <= mul_b;
      end

   // combinational partial products and adder tree
   wire [15:0] t0 = mul_b_reg[0] ? {8'b0, mul_a_reg}       : 16'd0;
   wire [15:0] t1 = mul_b_reg[1] ? {7'b0, mul_a_reg, 1'b0} : 16'd0;
   wire [15:0] t2 = mul_b_reg[2] ? {6'b0, mul_a_reg, 2'b0} : 16'd0;
   wire [15:0] t3 = mul_b_reg[3] ? {5'b0, mul_a_reg, 3'b0} : 16'd0;
   wire [15:0] t4 = mul_b_reg[4] ? {4'b0, mul_a_reg, 4'b0} : 16'd0;
   wire [15:0] t5 = mul_b_reg[5] ? {3'b0, mul_a_reg, 5'b0} : 16'd0;
   wire [15:0] t6 = mul_b_reg[6] ? {2'b0, mul_a_reg, 6'b0} : 16'd0;
   wire [15:0] t7 = mul_b_reg[7] ? {1'b0, mul_a_reg, 7'b0} : 16'd0;

   wire [15:0] s0 = t0 + t1;
   wire [15:0] s1 = t2 + t3;
   wire [15:0] s2 = t4 + t5;
   wire [15:0] s3 = t6 + t7;
   wire [15:0] prod = s0 + s1 + s2 + s3;

   // output pipeline
   reg [15:0] mul_prod_reg;
   reg [15:0] mul_out_reg;

   always @(posedge clk or negedge rst_n)
      if (!rst_n) begin
         mul_prod_reg <= 16'd0;
         mul_out_reg  <= 16'd0;
         mul_out      <= 16'd0;
      end
      else begin
         mul_prod_reg <= prod;
         mul_out_reg  <= mul_prod_reg;
         mul_out      <= mul_out_reg;
      end

endmodule
