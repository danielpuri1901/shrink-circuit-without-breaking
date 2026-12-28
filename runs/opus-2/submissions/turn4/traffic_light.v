`timescale 1ns/1ns

module traffic_light
    (
      input rst_n,
      input clk,
      input pass_request,
      output wire [7:0] clock,
      output reg red,
      output reg yellow,
      output reg green
    );

  parameter idle = 2'd0,
            s1_red = 2'd1,
            s2_yellow = 2'd2,
            s3_green = 2'd3;

  // The count never exceeds 60, and the colour registers act as the state.
  reg [5:0] q;
  assign clock = {2'b00, q};

  // x: next colour is red (currently yellow or just out of reset)
  wire x   = ~(red | green);

  // Pass request with count >= 12 (at 11 a plain decrement also gives 10)
  wire m   = ~(q[5] | q[4]);
  wire n   = ~(q[3] & q[2]);
  wire c   = ~(m & n);
  wire pn  = ~(pass_request & c);

  // Count == 1 (the count is never 0)
  wire a3  = ~(q[2] | q[1]);
  wire ga  = ~(a3 & m);
  wire one = ~(ga | q[3]);

  // Out of reset, the colour changes at count 8
  wire s   = ~(x & a3);
  wire i8  = ~(s | q[0]);
  wire ln  = ~(one | i8);  // low: colour change

  // Borrow into bit 3, or the reload point when not green
  wire g   = ~(green | q[3]);
  wire gn  = ~g;
  wire k   = ~(q[0] & gn);
  wire yn  = ~(a3 & k);

  // Data override for loading 10; harmless at idle count 9
  wire v   = ~(pn & s);
  wire vn  = ~v;

  wire d0  = ~(q[0] | v);
  wire e0  = ~(one & green); // 1 -> 5 keeps bit 0

  wire d1  = ~(q[1] & pn);
  wire f1  = ~(q[0] & pn);
  wire f1n = ~f1;
  wire ye  = ~(yellow & a3);
  wire e1  = ~(f1n & ye);

  wire t   = ~(d1 & f1);
  wire d2  = ~(q[2] | v);
  wire e2  = ~(ln & t);

  wire d3  = ~(q[3] & vn);
  wire e3  = ~(pn & yn);

  wire m4  = ~(yn | q[3]);
  wire d4  = ~(q[4] | v);
  wire h4  = ~(v | m4);    // hold bit 4
  wire z   = ~(m4 & d4);
  wire e5  = ~(z & pn);

  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      red    <= 1'b0;
      green  <= 1'b0;
      yellow <= 1'b0;
    end else if (!ln) begin
      red    <= x;
      green  <= red;
      yellow <= green;
    end

  always @(posedge clk or negedge rst_n)
    if (!rst_n) q[0] <= 1'b0;
    else if (e0) q[0] <= d0;

  always @(posedge clk or negedge rst_n)
    if (!rst_n) q[1] <= 1'b1;
    else if (e1) q[1] <= d1;

  always @(posedge clk or negedge rst_n)
    if (!rst_n) q[2] <= 1'b0;
    else if (e2) q[2] <= d2;

  always @(posedge clk or negedge rst_n)
    if (!rst_n) q[3] <= 1'b1;
    else if (e3) q[3] <= d3;

  always @(posedge clk or negedge rst_n)
    if (!rst_n) q[4] <= 1'b0;
    else if (!h4) q[4] <= d4;

  always @(posedge clk or negedge rst_n)
    if (!rst_n) q[5] <= 1'b0;
    else if (e5) q[5] <= red;

endmodule
