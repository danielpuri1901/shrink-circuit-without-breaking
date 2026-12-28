// multi_pipe_4bit. Reset asynchronous, active low. No valid signal, so mul_out always matters.
`include "diff.svh"
module pair(input clk, input clk_b, input rst, input boot, input [159:0] stim, output bad);
  parameter STEPS = 40000, RESET_ONE_IN = 30, CLOCKS = 1;
  wire [7:0] ro, do_;
  ref_multi_pipe_4bit r(.clk(clk), .rst_n(!rst), .mul_a(stim[3:0]), .mul_b(stim[7:4]), .mul_out(ro));
  multi_pipe_4bit d(.clk(clk), .rst_n(!rst), .mul_a(stim[3:0]), .mul_b(stim[7:4]), .mul_out(do_));
  assign bad = `DIFF(ro, do_);
endmodule
