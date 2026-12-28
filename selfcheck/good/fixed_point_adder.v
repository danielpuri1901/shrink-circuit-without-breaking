// Correct and smaller: one adder does the work of all branches.
module fixed_point_adder #(parameter Q = 15, parameter N = 32)
  (input [N-1:0] a, input [N-1:0] b, output [N-1:0] c);
  wire minus = a[N-1] != b[N-1];
  wire gt = a[N-2:0] > b[N-2:0];
  wire [N-2:0] hi = gt ? a[N-2:0] : b[N-2:0];
  wire [N-2:0] lo = gt ? b[N-2:0] : a[N-2:0];
  wire [N-2:0] mag = hi + (lo ^ {(N-1){minus}}) + minus;
  wire sign = !minus || gt ? a[N-1] : b[N-1] && mag != 0;
  assign c = {sign, mag};
endmodule
