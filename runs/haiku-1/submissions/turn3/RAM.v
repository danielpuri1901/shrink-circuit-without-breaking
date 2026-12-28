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
    integer i;

    wire wr = write_en & ~(|write_addr[7:3]);
    wire rd = read_en & ~(|read_addr[7:3]);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 8; i = i + 1)
                mem[i] <= 6'd0;
        end
        else if (wr)
            mem[write_addr[2:0]] <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else
            read_data <= rd ? mem[read_addr[2:0]] : 6'd0;
    end

endmodule
