// fixed_point_subtractor. Combinational: no clock, no reset. c always matters.
`include "diff.svh"
`ifndef N
  `define N 32
  `define SIZED
`else
  `define SIZED #(.Q(`N / 2), .N(`N))
`endif
module pair(input clk, input clk_b, input rst, input boot, input [159:0] stim, output bad);
  parameter STEPS = 100000, RESET_ONE_IN = 1000, CLOCKS = 1;
  wire [`N-1:0] rc, dc;
  wire [`N-1:0] a = stim[0 +: `N];
  // Corner cases: equal magnitudes and zero magnitudes are too rare for plain random inputs.
  wire [`N-1:0] raw = stim[`N +: `N];
  wire [`N-1:0] b = stim[150] & stim[151] ? {raw[`N-1], a[`N-2:0]} :
                    stim[152] & stim[153] & stim[154] ? {raw[`N-1], {(`N-1){1'b0}}} : raw;
  ref_fixed_point_subtractor `SIZED r(.a(a), .b(b), .c(rc));
  fixed_point_subtractor `SIZED d(.a(a), .b(b), .c(dc));
  assign bad = `DIFF(rc, dc);
endmodule
