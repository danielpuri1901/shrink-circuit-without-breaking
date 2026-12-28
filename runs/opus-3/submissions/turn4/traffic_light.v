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

    // Down counter bits; the count never exceeds 60
    reg b0, b1, b2, b3, b4, b5;

    // Registered end of phase: high while count is 1,
    // or while count is 8 in the start-up phase
    reg ld;

    assign clock = {2'b00, b5, b4, b3, b2, b1, b0};

    wire n   = ~(red | green);
    wire z2  = ~(b0 | b1);
    wire h   = ~(b5 | b4);
    wire q   = ~(b3 & b2);
    wire gt  = ~(h & q);          // count >= 12, only possible in green

    // Look-ahead: count is 2, or count is 9 in the start-up phase
    wire p   = ~(n & b0);
    wire v   = ~(b3 & p);
    wire nb3 = ~b3;
    wire x   = ~(b0 & nb3);
    wire g   = ~(v & x);
    wire dl  = ~(b2 | g);

    // Load 10: pass request, or entering red
    wire nP  = ~(pass_request & gt);
    wire nLn = ~(ld & n);
    wire y   = ~(nP & nLn);
    wire ny  = ~y;

    // Per-bit enables and next values.
    // While ld is high b1 and b2 are 0, so the shorter nP term
    // is enough wherever ld already forces the enable.
    wire e0  = ~(ld & green);
    wire d0  = ~(b0 | y);
    wire e1  = ~(b0 & ny);
    wire d1  = ~(b1 & nP);
    wire nc  = ~(z2 | ld);
    wire e2  = ~(nP & nc);
    wire d2  = ~(b2 | y);
    wire t3  = ~(nc | b2);
    wire s   = ~(t3 & e0);
    wire e3  = ~(nP & s);
    wire d3  = ~(b3 & ny);
    wire ne4 = ~(e3 & d3);
    wire d4  = ~(b4 | y);
    wire t5  = ~(ne4 | b4);
    wire ne5 = ~(y | t5);

    always @(posedge clk or negedge rst_n)
        if (!rst_n) ld <= 1'b0;
        else if (h) ld <= dl;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) b0 <= 1'b0;
        else if (e0) b0 <= d0;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) b1 <= 1'b1;
        else if (e1) b1 <= d1;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) b2 <= 1'b0;
        else if (e2) b2 <= d2;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) b3 <= 1'b1;
        else if (e3) b3 <= d3;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) b4 <= 1'b0;
        else if (ne4) b4 <= b4;
        else b4 <= d4;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) b5 <= 1'b0;
        else if (ne5) b5 <= b5;
        else b5 <= red;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) red <= 1'b0;
        else if (ld) red <= n;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) green <= 1'b0;
        else if (ld) green <= red;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) yellow <= 1'b0;
        else if (ld) yellow <= green;

endmodule
