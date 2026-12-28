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
        else begin
            for (i = 0; i < 8; i = i + 1)
                if (write_en && (wa == i))
                    mem[i] <= write_data;
        end
    end

    wire [5:0] lo0 = ra[0] ? mem[1] : mem[0];
    wire [5:0] lo1 = ra[0] ? mem[3] : mem[2];
    wire [5:0] lo2 = ra[0] ? mem[5] : mem[4];
    wire [5:0] lo3 = ra[0] ? mem[7] : mem[6];
    wire [5:0] mid0 = ra[1] ? lo1 : lo0;
    wire [5:0] mid1 = ra[1] ? lo3 : lo2;
    wire [5:0] rd   = ra[2] ? mid1 : mid0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else
            read_data <= rd & {6{read_en}};
    end

endmodule
