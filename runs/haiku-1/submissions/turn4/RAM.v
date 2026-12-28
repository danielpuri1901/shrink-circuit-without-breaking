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
        else begin
            for (i = 0; i < 8; i = i + 1)
                if (wr && (write_addr[2:0] == i))
                    mem[i] <= write_data;
        end
    end

    wire [5:0] m01 = read_addr[0] ? mem[1] : mem[0];
    wire [5:0] m23 = read_addr[0] ? mem[3] : mem[2];
    wire [5:0] m45 = read_addr[0] ? mem[5] : mem[4];
    wire [5:0] m67 = read_addr[0] ? mem[7] : mem[6];
    wire [5:0] n0  = read_addr[1] ? m23 : m01;
    wire [5:0] n1  = read_addr[1] ? m67 : m45;
    wire [5:0] sel = read_addr[2] ? n1 : n0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else
            read_data <= sel & {6{rd}};
    end

endmodule
