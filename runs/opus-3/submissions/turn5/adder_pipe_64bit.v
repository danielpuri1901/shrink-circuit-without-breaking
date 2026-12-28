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
    output [DATA_WIDTH:0] result,
    output reg o_en
);

// The sum is formed by a minimal ripple chain and then delayed.
// The top sum bit is registered as its two half terms (nand / nor), and
// these are merged one stage later. The nand term is shared with the carry
// out, and the carry out stays the only longest path.
reg stage1;
reg stage2;
reg stage3;

reg [DATA_WIDTH:0] r1;
reg [DATA_WIDTH:0] r2;
reg [DATA_WIDTH:0] r3;
reg [DATA_WIDTH:0] r4;
reg nm;

wire [DATA_WIDTH:0] c;
wire [DATA_WIDTH-1:0] s;
wire [DATA_WIDTH-1:0] tn;
wire [DATA_WIDTH-1:0] n;

assign c[0] = 1'b0;

genvar i;
generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : fa
        wire gn;
        wire h;
        assign gn = ~(adda[i] & addb[i]);
        assign h = ~(~gn | ~(adda[i] | addb[i]));
        assign tn[i] = ~(h & c[i]);
        assign n[i] = ~(h | c[i]);
        assign s[i] = ~(~tn[i] | n[i]);
        assign c[i+1] = ~(gn & tn[i]);
    end
endgenerate

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        stage1 <= 1'b0;
        stage2 <= 1'b0;
        stage3 <= 1'b0;
        o_en <= 1'b0;
    end
    else begin
        stage1 <= i_en;
        stage2 <= stage1;
        stage3 <= stage2;
        o_en <= stage3;
    end
end

// r1[DATA_WIDTH-1] holds the nand term of the top sum bit, nm its nor term.
always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        r1 <= 'd0;
        nm <= 1'b0;
    end
    else if (i_en) begin
        r1 <= {c[DATA_WIDTH], s};
        r1[DATA_WIDTH-1] <= tn[DATA_WIDTH-1];
        nm <= n[DATA_WIDTH-1];
    end
end

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        r2 <= 'd0;
        r3 <= 'd0;
        r4 <= 'd0;
    end
    else begin
        r2 <= r1;
        r2[DATA_WIDTH-1] <= r1[DATA_WIDTH-1] & ~nm;
        r3 <= r2;
        r4 <= r3;
    end
end

assign result = r4;

endmodule
