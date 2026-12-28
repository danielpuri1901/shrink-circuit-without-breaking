// Cycle-accurate equivalent of the 4-stage adder: result holds the last
// enabled sum, 4 clocks after its input; one new operand pair per clock
// Area-first: the whole carry chain is in one stage (between ranks 2 and 3),
// so the critical path is DATA_WIDTH bits long instead of STG_WIDTH bits
// The chain carries the inverted carry and is built from NOR gates only:
//   n = ~(q | cn_in), cn_out = ~(g | n), with q = ~(a ^ b), g = a & b
// Internal data ranks need no reset: result only loads when stage3 is set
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
// Inverted carry out of each bit; the top entry is the registered true carry
wire [DATA_WIDTH-1:0] cn;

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
        reg s3;

        // Rank 1: the gates are absorbed in synchronous set/reset flops
        always @(posedge clk)
            if (adda[i]) g1 <= addb[i];
            else         g1 <= 1'b0;

        always @(posedge clk)
            if (adda[i]) h1 <= 1'b1;
            else         h1 <= addb[i];

        if (i == 0) begin : lo
            reg p2;
            reg gn2;
            always @(posedge clk)
                if (g1) p2 <= 1'b0;
                else    p2 <= h1;
            always @(posedge clk) gn2 <= ~g1;
            always @(posedge clk) s3 <= p2;
            assign cn[i] = gn2;
        end
        else begin : hi
            reg q2;    // ~(a ^ b)
            reg g2;
            wire n;
            wire z;

            // Rank 2
            always @(posedge clk)
                if (h1) q2 <= g1;
                else    q2 <= 1'b1;

            always @(posedge clk) g2 <= g1;

            assign n = ~(q2 | cn[i-1]);
            assign z = ~(q2 & cn[i-1]);

            // Rank 3: q2 ^ cn
            always @(posedge clk)
                if (n) s3 <= 1'b0;
                else   s3 <= z;

            if (i == DATA_WIDTH-1) begin : top
                reg c3;
                always @(posedge clk)
                    if (n) c3 <= 1'b1;
                    else   c3 <= g2;
                assign cn[i] = c3;
            end
            else begin : mid
                assign cn[i] = ~(g2 | n);
            end
        end

        assign sum3[i] = s3;
    end
endgenerate

// The top carry is already registered, in true polarity, in rank 3
assign sum3[DATA_WIDTH] = cn[DATA_WIDTH-1];

endmodule
