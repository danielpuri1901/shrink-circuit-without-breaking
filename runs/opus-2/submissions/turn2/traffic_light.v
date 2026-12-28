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

  // tn low: count == 1
  wire a3  = ~(q[2] | q[1]);
  wire u   = ~(c | q[3]);
  wire tn  = ~(a3 & u);

  // y: low three bits are zero, or count == 1
  wire k   = ~(q[0] & tn);
  wire yn  = ~(a3 & k);
  wire y   = ~yn;

  wire np  = ~(x & y);
  wire l   = ~(tn & np);   // colour change
  wire v   = ~(pn & np);   // load 10
  wire vn  = ~v;

  wire d0  = ~(q[0] | v);
  wire e0  = ~(l & green); // low when green ends (1 -> 5 keeps bit 0)
  wire d1  = ~(q[1] & vn);
  wire e1  = ~(q[0] & vn);
  wire t   = ~(d1 & e1);
  wire d2  = ~(q[2] | v);
  wire e2  = ~(tn & t);
  wire yg  = ~(y & e0);
  wire d3  = ~(q[3] & vn);
  wire e3  = ~(vn & yg);
  wire h4  = ~(e3 & d3);   // hold bit 4
  wire e4  = ~h4;
  wire d4  = ~(q[4] | v);
  wire p4  = ~(q[4] & vn);
  wire h5  = ~(e4 & p4);   // hold bit 5

  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      red    <= 1'b0;
      green  <= 1'b0;
      yellow <= 1'b0;
    end else if (l) begin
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
    else if (h4) q[4] <= q[4];
    else q[4] <= d4;

  always @(posedge clk or negedge rst_n)
    if (!rst_n) q[5] <= 1'b0;
    else if (h5) q[5] <= q[5];
    else q[5] <= red;

endmodule
