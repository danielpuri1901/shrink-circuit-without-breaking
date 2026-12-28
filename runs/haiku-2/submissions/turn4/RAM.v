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

    reg [47:0] mem;

    wire [2:0] wa = write_addr[2:0];
    wire [2:0] ra = read_addr[2:0];

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : g
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n)
                    mem[6*i +: 6] <= 6'd0;
                else if (write_en && (wa == i))
                    mem[6*i +: 6] <= write_data;
            end
        end
    endgenerate

    wire [5:0] m0 = mem[5:0];
    wire [5:0] m1 = mem[11:6];
    wire [5:0] m2 = mem[17:12];
    wire [5:0] m3 = mem[23:18];
    wire [5:0] m4 = mem[29:24];
    wire [5:0] m5 = mem[35:30];
    wire [5:0] m6 = mem[41:36];
    wire [5:0] m7 = mem[47:42];

    wire [5:0] lo0 = ra[0] ? m1 : m0;
    wire [5:0] lo1 = ra[0] ? m3 : m2;
    wire [5:0] lo2 = ra[0] ? m5 : m4;
    wire [5:0] lo3 = ra[0] ? m7 : m6;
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
