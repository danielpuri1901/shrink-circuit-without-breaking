`timescale 1ns/1ns

module traffic_light
    (
        input rst_n,
        input clk,
        input pass_request,
        output wire[7:0]clock,
        output reg red,
        output reg yellow,
        output reg green
    );

    reg [5:0] cnt;
    reg a, b;   // phase: 00 idle, 01 red, 11 green, 10 yellow

    wire idle = ~a & ~b;
    wire rot  = ~cnt[1] & (cnt[0] ? ~(cnt[5] | cnt[4] | cnt[3] | cnt[2]) : idle);
    wire pass = pass_request & (cnt[5] | cnt[4] | (cnt[3] & (cnt[2] | (cnt[1] & cnt[0]))));
    wire ld   = rot | pass;

    wire rB = rot & b;        // leaving red or green
    wire rG = rB & a;         // leaving green -> load 5
    wire rR = rB & ~a;        // leaving red   -> load 60

    wire [5:0] dec = cnt - 6'd1;
    wire [5:0] nxt = ld ? {rR, rR, ~rG, rB, ~rB, rG} : dec;

    assign clock = {2'b00, cnt};

    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            a <= 1'b0;
            b <= 1'b0;
        end
        else if (rot) begin
            a <= b;
            b <= ~(a & b);
        end

    always @(posedge clk or negedge rst_n)
        if (!rst_n)
            cnt <= 6'd10;
        else
            cnt <= nxt;

    always @* begin
        red    = ~a & b;
        yellow = a & ~b;
        green  = a & b;
    end

endmodule
