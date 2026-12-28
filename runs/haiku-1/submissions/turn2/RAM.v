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

    reg [5:0] mem [0:11];
    integer i;

    wire wr = write_en & ~(|write_addr[7:4]) & ~(write_addr[3] & write_addr[2]);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 12; i = i + 1)
                mem[i] <= 6'd0;
        end
        else if (wr)
            mem[write_addr[3:0]] <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else
            read_data <= read_en ? mem[read_addr[3:0]] : 6'd0;
    end

endmodule
