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
	reg [1:0] st;
	reg [1:0] st_d1;
	reg [1:0] st_d2;

	// cnt == 3
	wire c3 = ~cnt[5] & ~cnt[4] & ~cnt[3] & ~cnt[2] & cnt[1] & cnt[0];
	// cnt > 10 only occurs in green
	wire gt10 = cnt[5] | cnt[4] | (cnt[3] & (cnt[2] | (cnt[1] & cnt[0])));

	wire pass_hit = pass_request & gt10;
	// phase starts seen through the 1-cycle delayed state
	wire rs  = st_d1[0] & ~st_d2[0];
	wire r60 = st_d1[1] & ~st_d2[1];
	wire r5  = st_d1[1] & ~st_d1[0] & st_d2[0];
	wire r10 = pass_hit | rs;

	// cnt - 1, bit by bit
	wire z3  = ~cnt[2] & ~cnt[1] & ~cnt[0];
	wire z4  = ~cnt[3] & z3;
	wire dd1 = ~(cnt[1] ^ cnt[0]);
	wire dd2 = cnt[2] ^ (~cnt[1] & ~cnt[0]);
	wire dd3 = cnt[3] ^ z3;
	wire dd4 = cnt[4] ^ z4;
	wire dd5 = cnt[5] ^ (~cnt[4] & z4);

	wire n0 = r5 | (~cnt[0] & ~r10);
	wire n1 = r10 | dd1;
	wire n2 = r60 | r5 | (dd2 & ~r10);
	wire n3 = r10 | r60 | dd3;
	wire n4 = r60 | (dd4 & ~r10);
	wire n5 = r60 | (dd5 & ~r10);

	// encoding: idle=00, red=01, green=11, yellow=10
	// hold unless advancing; advance: 00->01, 01->11, 11->10, 10->01
	wire adv = c3 | (~st[1] & ~st[0]);
	wire [1:0] st_nx = adv ? {st[0], ~(st[1] & st[0])} : st;

	always @(posedge clk or negedge rst_n)
	begin
		if (!rst_n)
		begin
			st <= idle;
			st_d1 <= idle;
			st_d2 <= idle;
		end
		else
		begin
			st <= st_nx;
			st_d1 <= st;
			st_d2 <= st_d1;
		end
	end

	always @(posedge clk or negedge rst_n)
	begin
		if (!rst_n)
			cnt <= 6'd10;
		else
			cnt <= {n5, n4, n3, n2, n1, n0};
	end

	assign clock = {2'b00, cnt};

	always @(*)
	begin
		red    = ~st_d2[1] & st_d2[0];
		yellow = st_d2[1] & ~st_d2[0];
		green  = st_d2[1] & st_d2[0];
	end

endmodule
