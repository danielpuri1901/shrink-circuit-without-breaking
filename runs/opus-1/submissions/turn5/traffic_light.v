`timescale 1ns/1ns

// NOTE: checked by hand only; this version has not been synthesized or simulated,
// so its cell count is not confirmed.
module traffic_light
    (
      input rst_n,
      input clk,
      input pass_request,
      output wire [7:0] clock,
      output reg red,
      output wire yellow,
      output reg green
    );

    parameter idle = 2'd0,
              s1_red = 2'd1,
              s2_yellow = 2'd2,
              s3_green = 2'd3;

    // Down counter bits (count never exceeds 60, never reaches 0)
    reg c0, c1, c2, c3, c4, c5;
    assign clock = {2'b00, c5, c4, c3, c2, c1, c0};

    // Neither red nor green: startup (count 10..8) or yellow (count 5..1).
    // c3 tells the two apart, so yellow needs no register.
    wire n   = ~(red | green);
    wire nn  = ~n;
    assign yellow = ~(nn | c3);

    // Zero detection on the low bits
    wire m   = ~(c2 | c1);
    wire a   = ~(c3 & c0);
    wire nf  = ~(m & a);          // low when c[3:1]==0 or c[2:0]==0
    wire q   = ~(c3 | nf);        // c[3:1] == 0
    wire k   = ~(c5 | c4);
    wire nl  = ~(q & k);          // low when count is 1

    // Load 10: end of yellow, end of startup, or pass request
    wire tt  = ~(nn | nf);
    wire x   = ~(c3 & c2);
    wire hi  = ~(k & x);          // count >= 12, only possible in green
    wire tb  = ~(pass_request & hi);
    wire w   = ~tb;
    wire nt  = ~(tt | w);
    wire t   = ~nt;

    // Upper bits update: borrow, load 60, or load 10
    wire g0  = ~(c0 & green);
    wire nu  = ~(q & g0);
    wire e4  = ~(nt & nu);
    wire d4  = ~(c4 | t);
    wire z   = ~(nu | c4);
    wire h5  = ~(w | z);          // c5 changes on pass load or borrow through c4
    wire e3  = ~(nf & c3);        // c3 low: e4 is always its next value

    // Lower bits
    wire d0  = ~(c0 | t);
    wire h0  = ~(nl | g0);
    wire d1  = ~(c1 & tb);        // c1 is already low at the other loads
    wire e1  = ~(c0 & nt);
    wire z0  = ~(c1 | c0);
    wire h   = ~(z0 | w);         // c2 is already low at the other loads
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

endmodule
