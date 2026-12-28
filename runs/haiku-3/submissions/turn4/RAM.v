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

    reg [5:0] m0, m1, m2, m3, m4, m5, m6, m7;

    wire [2:0] wa = write_addr[2:0];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m0 <= 6'd0; m1 <= 6'd0; m2 <= 6'd0; m3 <= 6'd0;
            m4 <= 6'd0; m5 <= 6'd0; m6 <= 6'd0; m7 <= 6'd0;
        end
        else if (write_en) begin
            case (wa)
                3'd0: m0 <= write_data;
                3'd1: m1 <= write_data;
                3'd2: m2 <= write_data;
                3'd3: m3 <= write_data;
                3'd4: m4 <= write_data;
                3'd5: m5 <= write_data;
                3'd6: m6 <= write_data;
                default: m7 <= write_data;
            endcase
        end
    end

    wire [5:0] rd;
    assign rd = (read_addr[2:0] == 3'd0) ? m0 :
                (read_addr[2:0] == 3'd1) ? m1 :
                (read_addr[2:0] == 3'd2) ? m2 :
                (read_addr[2:0] == 3'd3) ? m3 :
                (read_addr[2:0] == 3'd4) ? m4 :
                (read_addr[2:0] == 3'd5) ? m5 :
                (read_addr[2:0] == 3'd6) ? m6 : m7;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else
            read_data <= read_en ? rd : 6'd0;
    end

endmodule
