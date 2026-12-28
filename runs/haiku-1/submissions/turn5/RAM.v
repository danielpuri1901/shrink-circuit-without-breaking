`timescale 1ns/1ns

module RAM (
	input clk,
	input rst_n,

	input write_en,
	input [7:0]write_addr,
	input [5:0]write_data,

	input read_en,
	input [7:0]read_addr,
	output reg [5:0]read_data
);

    reg [5:0] mem [0:7];

    wire wr = write_en & ~(|write_addr[7:3]);
    wire rd = read_en & ~(|read_addr[7:3]);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mem[0] <= 6'd0;
            mem[1] <= 6'd0;
            mem[2] <= 6'd0;
            mem[3] <= 6'd0;
            mem[4] <= 6'd0;
            mem[5] <= 6'd0;
            mem[6] <= 6'd0;
            mem[7] <= 6'd0;
        end
        else if (wr)
            mem[write_addr[2:0]] <= write_data;
    end

    wire [5:0] m01 = read_addr[0] ? mem[1] : mem[0];
    wire [5:0] m23 = read_addr[0] ? mem[3] : mem[2];
    wire [5:0] m45 = read_addr[0] ? mem[5] : mem[4];
    wire [5:0] m67 = read_addr[0] ? mem[7] : mem[6];
    wire [5:0] n0  = read_addr[1] ? m23 : m01;
    wire [5:0] n1  = read_addr[1] ? m67 : m45;

    wire r1 = rd & read_addr[2];
    wire r0 = rd & ~read_addr[2];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else
            read_data <= (n1 & {6{r1}}) | (n0 & {6{r0}});
    end

endmodule
