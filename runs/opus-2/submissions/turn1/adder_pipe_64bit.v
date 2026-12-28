// Cycle-accurate equivalent of the 4-stage adder: result holds the last
// enabled sum, 4 clocks after its input; one new operand pair per clock.
// Area-first: the whole carry chain is in one stage (between ranks 2 and 3),
// so the critical path is DATA_WIDTH bits long instead of STG_WIDTH bits.
// Internal data ranks need no reset: result only loads when stage3 is set.
module adder_pipe_64bit
#(
    parameter DATA_WIDTH = 64,
    parameter STG_WIDTH = 16
)
(
    input clk,
    input rst_n,
    input i_en,
    input [DATA_WIDTH-1:0] adda,
    input [DATA_WIDTH-1:0] addb,
    output reg [DATA_WIDTH:0] result,
    output reg o_en
);

reg stage1;
reg stage2;
reg stage3;

wire [DATA_WIDTH:0] sum3;

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        stage1 <= 1'b0;
        stage2 <= 1'b0;
        stage3 <= 1'b0;
        o_en   <= 1'b0;
    end
    else begin
        stage1 <= i_en;
        stage2 <= stage1;
        stage3 <= stage2;
        o_en   <= stage3;
    end
end

always @(posedge clk, negedge rst_n) begin
    if (!rst_n)
        result <= 'd0;
    else if (stage3)
        result <= sum3;
end

genvar i;
generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : gb
        reg g1;    // a & b
        reg h1;    // a | b
        reg p2;    // a ^ b
        reg s3;
        wire co;

        // Rank 1: the gates are absorbed in synchronous set/reset flops
        always @(posedge clk)
            if (adda[i]) g1 <= addb[i];
            else         g1 <= 1'b0;

        always @(posedge clk)
            if (adda[i]) h1 <= 1'b1;
            else         h1 <= addb[i];

        // Rank 2
        always @(posedge clk)
            if (g1) p2 <= 1'b0;
            else    p2 <= h1;

        if (i == 0) begin : lo
            reg g2;
            always @(posedge clk) g2 <= g1;
            always @(posedge clk) s3 <= p2;
            assign co = g2;
        end
        else begin : hi
            wire ci;
            wire m;
            wire z;
            assign ci = gb[i-1].co;
            assign m = (~p2) | (~ci);
            assign z = (~p2) & (~ci);

            // Rank 3: p2 ^ ci
            always @(posedge clk)
                if (z) s3 <= 1'b0;
                else   s3 <= m;

            if (i == DATA_WIDTH-1) begin : top
                reg g2;
                reg c3;
                always @(posedge clk) g2 <= g1;
                always @(posedge clk)
                    if (m) c3 <= g2;
                    else   c3 <= 1'b1;
                assign co = c3;
            end
            else begin : mid
                reg gn2;
                always @(posedge clk)
                    if (g1) gn2 <= 1'b0;
                    else    gn2 <= 1'b1;
                assign co = ~(gn2 & m);
            end
        end

        assign sum3[i] = s3;
    end
endgenerate

assign sum3[DATA_WIDTH] = gb[DATA_WIDTH-1].co;

endmodule
