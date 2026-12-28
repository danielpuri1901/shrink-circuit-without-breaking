// adder_pipe_64bit. Reset asynchronous, active low. o_en always matters.
// result matters only while o_en is 1.
`include "diff.svh"
module pair(input clk, input clk_b, input rst, input boot, input [159:0] stim, output bad);
  parameter STEPS = 40000, RESET_ONE_IN = 40, CLOCKS = 1;
  wire i_en = stim[128] | stim[129];
  wire [63:0] a = stim[63:0];
  wire [63:0] b = stim[130] ? ~stim[63:0] + stim[131] : stim[127:64];  // long carry chains
  wire [64:0] rs, ds;
  wire ro, do_;
  ref_adder_pipe_64bit r(.clk(clk), .rst_n(!rst), .i_en(i_en), .adda(a), .addb(b), .result(rs), .o_en(ro));
  adder_pipe_64bit d(.clk(clk), .rst_n(!rst), .i_en(i_en), .adda(a), .addb(b), .result(ds), .o_en(do_));
  assign bad = `DIFF(ro, do_) || (ro && `DIFF(rs, ds));
endmodule
