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
// The XOR of the top sum bit is done one stage later (one extra register).
// The carry out is then the only longest path, so the mapper has no reason
// to build the carry chain in both polarities.
reg stage1;
reg stage2;
reg stage3;

reg [DATA_WIDTH:0] r1;
reg [DATA_WIDTH:0] r2;
reg [DATA_WIDTH:0] r3;
reg [DATA_WIDTH:0] r4;
reg hm;

wire [DATA_WIDTH:0] c;
wire [DATA_WIDTH-1:0] s;
wire [DATA_WIDTH-1:0] h;

assign c[0] = 1'b0;

genvar i;
generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : fa
        wire g;
        wire t;
        assign g = adda[i] & addb[i];
        assign h[i] = ~(g | ~(adda[i] | addb[i]));
        assign t = h[i] & c[i];
        assign s[i] = ~(t | ~(h[i] | c[i]));
        assign c[i+1] = g | t;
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

// r1[DATA_WIDTH-1] holds the carry into the top bit, hm its propagate term.
always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        r1 <= 'd0;
        hm <= 1'b0;
    end
    else if (i_en) begin
        r1 <= {c[DATA_WIDTH], s};
        r1[DATA_WIDTH-1] <= c[DATA_WIDTH-1];
        hm <= h[DATA_WIDTH-1];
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
        r2[DATA_WIDTH-1] <= r1[DATA_WIDTH-1] ^ hm;
        r3 <= r2;
        r4 <= r3;
    end
end

assign result = r4;

endmodule
