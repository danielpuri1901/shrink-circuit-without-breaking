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

// The sum is formed once by a minimal ripple chain and then delayed, so only
// DATA_WIDTH+1 bits are stored per pipeline stage.
// The chain works on the XNOR of the operands, so that both NOR terms of the
// carry are shared with the two XNOR functions of each full adder.
reg stage1;
reg stage2;
reg stage3;

reg [DATA_WIDTH:0] r1;
reg [DATA_WIDTH:0] r2;
reg [DATA_WIDTH:0] r3;
reg [DATA_WIDTH:0] r4;

wire [DATA_WIDTH:0] c;
wire [DATA_WIDTH-1:0] s;

assign c[0] = 1'b0;

genvar i;
generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : fa
        wire p;
        assign p = ~(adda[i] | addb[i]);
        if (i == 0) begin : first
            assign c[1] = adda[0] & addb[0];
            assign s[0] = ~(c[1] | p);
        end
        else begin : rest
            wire e;
            wire q;
            assign e = ~(adda[i] & ~addb[i]) & ~(~adda[i] & addb[i]);
            assign q = ~(e | c[i]);
            assign s[i] = q | (e & c[i]);
            assign c[i+1] = ~(p | q);
        end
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

always @(posedge clk, negedge rst_n) begin
    if (!rst_n)
        r1 <= 'd0;
    else if (i_en)
        r1 <= {c[DATA_WIDTH], s};
end

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        r2 <= 'd0;
        r3 <= 'd0;
        r4 <= 'd0;
    end
    else begin
        r2 <= r1;
        r3 <= r2;
        r4 <= r3;
    end
end

assign result = r4;

endmodule
