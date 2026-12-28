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
    wire [2:0] ra = read_addr[2:0];

    wire we0 = write_en & ~wa[2] & ~wa[1] & ~wa[0];
    wire we1 = write_en & ~wa[2] & ~wa[1] &  wa[0];
    wire we2 = write_en & ~wa[2] &  wa[1] & ~wa[0];
    wire we3 = write_en & ~wa[2] &  wa[1] &  wa[0];
    wire we4 = write_en &  wa[2] & ~wa[1] & ~wa[0];
    wire we5 = write_en &  wa[2] & ~wa[1] &  wa[0];
    wire we6 = write_en &  wa[2] &  wa[1] & ~wa[0];
    wire we7 = write_en &  wa[2] &  wa[1] &  wa[0];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) m0 <= 6'd0;
        else if (we0) m0 <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) m1 <= 6'd0;
        else if (we1) m1 <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) m2 <= 6'd0;
        else if (we2) m2 <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) m3 <= 6'd0;
        else if (we3) m3 <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) m4 <= 6'd0;
        else if (we4) m4 <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) m5 <= 6'd0;
        else if (we5) m5 <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) m6 <= 6'd0;
        else if (we6) m6 <= write_data;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) m7 <= 6'd0;
        else if (we7) m7 <= write_data;
    end

    wire [5:0] l0 = ra[0] ? m1 : m0;
    wire [5:0] l1 = ra[0] ? m3 : m2;
    wire [5:0] l2 = ra[0] ? m5 : m4;
    wire [5:0] l3 = ra[0] ? m7 : m6;
    wire [5:0] l4 = ra[1] ? l1 : l0;
    wire [5:0] l5 = ra[1] ? l3 : l2;
    wire [5:0] rd = ra[2] ? l5 : l4;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else
            read_data <= rd & {6{read_en}};
    end

endmodule
