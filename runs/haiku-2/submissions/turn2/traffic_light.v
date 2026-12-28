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

    wire rot  = (cnt == 6'd1) | (~a & ~b & ~cnt[1] & ~cnt[0]);
    wire pass = pass_request & (cnt[5] | cnt[4] | (cnt[3] & (cnt[2] | (cnt[1] & cnt[0]))));
    wire [5:0] load = rot ? ((~a & b) ? 6'd60 : (a & b) ? 6'd5 : 6'd10) : 6'd10;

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
        else if (pass | rot)
            cnt <= load;
        else
            cnt <= cnt - 6'd1;

    always @* begin
        red    = ~a & b;
        yellow = a & ~b;
        green  = a & b;
    end

endmodule
