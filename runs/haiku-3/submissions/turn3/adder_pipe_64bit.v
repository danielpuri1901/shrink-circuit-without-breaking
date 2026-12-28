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

reg stage1;
reg stage2;
reg stage3;

wire [DATA_WIDTH-1:0] gn;
wire [DATA_WIDTH-1:0] tn;
wire [DATA_WIDTH-1:0] pp;
wire [DATA_WIDTH-1:0] sm;
wire [DATA_WIDTH:0]   cy;

reg [DATA_WIDTH:0] p1;
reg [DATA_WIDTH:0] p2;
reg [DATA_WIDTH:0] p3;
reg [DATA_WIDTH:0] p4;

assign gn = adda & addb;
assign tn = adda | addb;
assign pp = tn & ~gn;
assign cy[0] = 1'b0;

genvar i;
generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : gen_fa
        assign sm[i]   = pp[i] ^ cy[i];
        assign cy[i+1] = gn[i] | (tn[i] & cy[i]);
    end
endgenerate

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        stage1 <= 1'b0;
        stage2 <= 1'b0;
        stage3 <= 1'b0;
        o_en   <= 1'b0;
        p1     <= 'd0;
        p2     <= 'd0;
        p3     <= 'd0;
        p4     <= 'd0;
    end
    else begin
        stage1 <= i_en;
        stage2 <= stage1;
        stage3 <= stage2;
        o_en   <= stage3;
        p1     <= {cy[DATA_WIDTH], sm};
        p2     <= p1;
        p3     <= p2;
        p4     <= p3;
    end
end

assign result = p4;

endmodule
