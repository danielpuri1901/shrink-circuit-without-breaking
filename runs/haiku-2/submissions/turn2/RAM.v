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

    wire [2:0] wa = write_addr[2:0];
    wire [2:0] ra = read_addr[2:0];

    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 8; i = i + 1)
                mem[i] <= 6'd0;
        end
        else if (write_en)
            mem[wa] <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else if (read_en)
            read_data <= mem[ra];
        else
            read_data <= 6'd0;
    end

endmodule
