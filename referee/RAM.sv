// RAM. Reset asynchronous, active low. read_data matters where the original defines it:
// words 8 to 11 have no reset value and addresses above 11 do not exist.
`include "diff.svh"
module pair(input clk, input clk_b, input rst, input boot, input [159:0] stim, output bad);
  parameter STEPS = 40000, RESET_ONE_IN = 100, CLOCKS = 1;
  wire we = stim[0], re = stim[1] | stim[2];
  wire [7:0] wa = {4'b0, stim[6:3]}, ra = {4'b0, stim[10:7]};
  wire [5:0] wd = stim[16:11];
  wire [5:0] ro, do_;
  ref_RAM r(.clk(clk), .rst_n(!rst), .write_en(we), .write_addr(wa), .write_data(wd), .read_en(re), .read_addr(ra), .read_data(ro));
  RAM d(.clk(clk), .rst_n(!rst), .write_en(we), .write_addr(wa), .write_data(wd), .read_en(re), .read_addr(ra), .read_data(do_));
  assign bad = `DIFF(ro, do_);
endmodule
