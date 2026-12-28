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

    // Down counter bits (count never exceeds 60)
    reg c0, c1, c2, c3, c4, c5;
    assign clock = {2'b00, c5, c4, c3, c2, c1, c0};

    // Zero detection on the low bits
    wire m   = ~(c2 | c1);
    wire nm  = ~m;
    wire q   = ~(c3 | nm);        // c[3:1] == 0
    wire b3  = ~(c0 | nm);        // c[2:0] == 0
    wire nf  = ~(q | b3);
    wire f   = ~nf;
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
    wire w4  = ~(c4 & nt);
    wire h5  = ~(e4 & w4);
    wire h3  = ~(e4 | f);

    // Lower bits
    wire d0  = ~(c0 | t);
    wire h0  = ~(nl | g0);
    wire d1  = ~(c1 & nt);
    wire e1  = ~(c0 & nt);
    wire ne1 = ~e1;
    wire w2  = ~(ne1 & nl);
    wire h2  = ~(d1 & w2);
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
        else if (h2) c2 <= c2;
        else c2 <= d2;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) c3 <= 1'b1;
        else if (h3) c3 <= c3;
        else c3 <= e4;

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
