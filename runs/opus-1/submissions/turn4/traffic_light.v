`timescale 1ns/1ns

// NOTE: no smaller version was found this round. The logic is unchanged from the
// accepted 43-cell circuit, and nothing was synthesized or simulated this time.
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

    // Down counter bits (count never exceeds 60, never reaches 0)
    reg c0, c1, c2, c3, c4, c5;
    assign clock = {2'b00, c5, c4, c3, c2, c1, c0};

    // Zero detection on the low bits
    wire m   = ~(c2 | c1);
    wire a   = ~(c3 & c0);
    wire nf  = ~(m & a);          // low when c[3:1]==0 or c[2:0]==0
    wire f   = ~nf;
    wire q   = ~(c3 | nf);        // c[3:1] == 0
    wire k   = ~(c5 | c4);
    wire nl  = ~(q & k);          // low when count is 1

    // Load 10: end of yellow, end of startup, or pass request
    wire n   = ~(red | green);
    wire ta  = ~(n & f);
    wire x   = ~(c3 & c2);
    wire hi  = ~(k & x);          // count >= 12, only possible in green
    wire tb  = ~(pass_request & hi);
    wire t   = ~(ta & tb);
    wire nt  = ~t;

    // Upper bits update: borrow, load 60, or load 10
    wire g0  = ~(c0 & green);
    wire nu  = ~(q & g0);
    wire e4  = ~(nt & nu);
    wire d4  = ~(c4 | t);
    wire w4  = ~(c4 & tb);        // c4 set: only a pass request can load 10
    wire h5  = ~(e4 & w4);
    wire e3  = ~(nf & c3);        // c3 low: e4 is always its next value

    // Lower bits
    wire d0  = ~(c0 | t);
    wire h0  = ~(nl | g0);
    wire d1  = ~(c1 & tb);        // c1 is already low at the other loads
    wire e1  = ~(c0 & nt);
    wire h   = ~(d1 & e1);        // (c1 | c0) and no load of 10
    wire e2  = ~(h & nl);
    wire d2  = ~(c2 | t);

    always @(posedge clk or negedge rst_n)
        if (!rst_n) c0 <= 1'b0;
        else if (h0) c0 <= c0;
        else c0 <= d0;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) c1 <= 1'b1;
        else if (e1) c1 <= d1;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) c2 <= 1'b0;
        else if (e2) c2 <= d2;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) c3 <= 1'b1;
        else if (e3) c3 <= e4;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) c4 <= 1'b0;
        else if (e4) c4 <= d4;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) c5 <= 1'b0;
        else if (h5) c5 <= c5;
        else c5 <= red;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) red <= 1'b0;
        else if (e4) red <= n;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) green <= 1'b0;
        else if (nl) green <= green;
        else green <= red;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) yellow <= 1'b0;
        else if (nl) yellow <= yellow;
        else yellow <= green;

endmodule
