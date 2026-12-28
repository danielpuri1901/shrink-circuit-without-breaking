// Correct and smaller: one carry chain of single gates, and only the sum is delayed.
// Icarus needs very long for such a chain, so this case tests the way over Verilator.
module adder_pipe_64bit #(parameter DATA_WIDTH = 64, parameter STG_WIDTH = 16)
  (input clk, input rst_n, input i_en, input [DATA_WIDTH-1:0] adda, input [DATA_WIDTH-1:0] addb,
   output reg [DATA_WIDTH:0] result, output reg o_en);
  wire [DATA_WIDTH:0] c, sum;
  assign c[0] = 1'b0;
  assign sum[DATA_WIDTH] = c[DATA_WIDTH];
  genvar i;
  generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : bits
      wire n1, n2, n3, p, n4, n5, n6;
      assign n1 = ~(adda[i] & addb[i]);
      assign n2 = ~(adda[i] & n1);
      assign n3 = ~(addb[i] & n1);
      assign p  = ~(n2 & n3);
      assign n4 = ~(p & c[i]);
      assign n5 = ~(p & n4);
      assign n6 = ~(c[i] & n4);
      assign sum[i] = ~(n5 & n6);
      assign c[i+1] = ~(n1 & n4);
    end
  endgenerate
  reg [2:0] stage;
  reg [DATA_WIDTH:0] r1, r2, r3;
  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {o_en, stage} <= 0; r1 <= 0; r2 <= 0; r3 <= 0; result <= 0;
    end else begin
      {o_en, stage} <= {stage, i_en};
      r1 <= sum; r2 <= r1; r3 <= r2; result <= r3;
    end
endmodule
