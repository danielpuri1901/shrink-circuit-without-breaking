// multi_pipe_8bit. Reset asynchronous, active low. mul_en_out always matters.
// mul_out matters only while mul_en_out is 1.
// The formal check runs out of time on the multiplier, so the simulation is long enough to
// try each of the 65,536 input pairs several times.
`include "diff.svh"
module pair(input clk, input clk_b, input rst, input boot, input [159:0] stim, output bad);
  parameter STEPS = 400000, RESET_ONE_IN = 40, CLOCKS = 1;
  wire en = stim[16] | stim[17];
  wire [15:0] ro, do_;
  wire rv, dv;
  ref_multi_pipe_8bit r(.clk(clk), .rst_n(!rst), .mul_en_in(en), .mul_a(stim[7:0]), .mul_b(stim[15:8]), .mul_en_out(rv), .mul_out(ro));
  multi_pipe_8bit d(.clk(clk), .rst_n(!rst), .mul_en_in(en), .mul_a(stim[7:0]), .mul_b(stim[15:8]), .mul_en_out(dv), .mul_out(do_));
  assign bad = `DIFF(rv, dv) || (rv && `DIFF(ro, do_));
endmodule
