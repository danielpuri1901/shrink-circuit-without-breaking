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

    wire [7:0] we;
    assign we[0] = write_en & (write_addr[2:0] == 3'd0);
    assign we[1] = write_en & (write_addr[2:0] == 3'd1);
    assign we[2] = write_en & (write_addr[2:0] == 3'd2);
    assign we[3] = write_en & (write_addr[2:0] == 3'd3);
    assign we[4] = write_en & (write_addr[2:0] == 3'd4);
    assign we[5] = write_en & (write_addr[2:0] == 3'd5);
    assign we[6] = write_en & (write_addr[2:0] == 3'd6);
    assign we[7] = write_en & (write_addr[2:0] == 3'd7);

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : g
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n)
                    mem[i] <= 6'd0;
                else if (we[i])
                    mem[i] <= write_data;
            end
        end
    endgenerate

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else
            read_data <= read_en ? mem[read_addr[2:0]] : 6'd0;
    end

endmodule
