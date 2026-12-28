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

    // Down counter bits; the count is always in 1..60
    reg b0, b1, b2, b3, b4, b5;

    assign clock = {2'b00, b5, b4, b3, b2, b1, b0};

    wire n   = ~(red | green);
    wire h   = ~(b5 | b4);
    wire q   = ~(b3 & b2);
    wire gt  = ~(h & q);          // count >= 12, only possible in green
    wire nP  = ~(pass_request & gt);

    // Count is 1 (count 0 never occurs)
    wire m   = ~(b2 | b3);
    wire nx  = ~(m & h);
    wire c   = ~(nx | b1);

    // Borrow into b2 and b3, also forced at count 1
    wire z2  = ~(b0 | b1);
    wire nc  = ~(z2 | c);
    wire t3  = ~(nc | b2);

    // Load 10: pass request, or entering red
    // (with n high, t3 is only true at yellow 1 and start-up 8)
    wire nL  = ~(t3 & n);
    wire y   = ~(nP & nL);
    wire ny  = ~y;

    // Per-bit enables and next values
    wire e0  = ~(c & green);
    wire d0  = ~(b0 | y);
    wire e1  = ~(b0 & ny);
    wire d1  = ~(b1 & ny);
    wire e2  = ~(ny & nc);
    wire d2  = ~(b2 | y);
    wire s   = ~(t3 & e0);
    wire e3  = ~(ny & s);
    wire d3  = ~(b3 & ny);
    wire ne4 = ~(e3 & d3);
    wire d4  = ~(b4 | y);
    wire t5  = ~(ne4 | b4);
    wire ne5 = ~(y | t5);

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

    // The b4 enable is active on entering and leaving red;
    // its other active cycles are in green, where n is 0
    always @(posedge clk or negedge rst_n)
        if (!rst_n) red <= 1'b0;
        else if (ne4) red <= red;
        else red <= n;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) green <= 1'b0;
        else if (c) green <= red;

    always @(posedge clk or negedge rst_n)
        if (!rst_n) yellow <= 1'b0;
        else if (c) yellow <= green;

endmodule
