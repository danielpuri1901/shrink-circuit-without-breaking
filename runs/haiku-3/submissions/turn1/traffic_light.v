`timescale 1ns/1ns

module traffic_light
    (
		input rst_n,
		input clk,
		input pass_request,
		output wire[7:0]clock,
		output reg red,
		output reg yellow,
		output reg green
    );

	parameter 	idle = 2'd0,
				s1_red = 2'd1,
				s2_yellow = 2'd2,
				s3_green = 2'd3;

	reg [5:0] cnt;
	reg [1:0] state;
	reg p_red, p_yellow, p_green;

	wire cnt_is3 = (cnt == 6'd3);
	wire pass_hit = pass_request & green & (cnt > 6'd10);
	wire reload10 = pass_hit | (~red & p_red);
	wire reload60 = ~green & p_green;
	wire reload5  = ~yellow & p_yellow;

	always @(posedge clk or negedge rst_n)
	begin
		if (!rst_n)
		begin
			state <= idle;
			p_red <= 1'b0;
			p_green <= 1'b0;
			p_yellow <= 1'b0;
		end
		else
		begin
			case (state)
				idle:      state <= s1_red;
				s1_red:    state <= cnt_is3 ? s3_green  : s1_red;
				s3_green:  state <= cnt_is3 ? s2_yellow : s3_green;
				s2_yellow: state <= cnt_is3 ? s1_red    : s2_yellow;
				default:   state <= state;
			endcase
			p_red    <= (state == s1_red);
			p_green  <= (state == s3_green);
			p_yellow <= (state == s2_yellow);
		end
	end

	always @(posedge clk or negedge rst_n)
	begin
		if (!rst_n)
			cnt <= 6'd10;
		else if (reload10)
			cnt <= 6'd10;
		else if (reload60)
			cnt <= 6'd60;
		else if (reload5)
			cnt <= 6'd5;
		else
			cnt <= cnt - 6'd1;
	end

	assign clock = {2'b00, cnt};

	always @(posedge clk or negedge rst_n)
	begin
		if (!rst_n)
		begin
			yellow <= 1'b0;
			red <= 1'b0;
			green <= 1'b0;
		end
		else
		begin
			yellow <= p_yellow;
			red <= p_red;
			green <= p_green;
		end
	end

endmodule
