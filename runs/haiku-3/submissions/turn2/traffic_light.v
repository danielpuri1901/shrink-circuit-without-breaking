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
	reg [1:0] st_d1;
	reg [1:0] st_d2;

	wire c3  = ~cnt[5] & ~cnt[4] & ~cnt[3] & ~cnt[2] & cnt[1] & cnt[0];
	wire gt10 = cnt[5] | cnt[4] | (cnt[3] & (cnt[2] | (cnt[1] & cnt[0])));

	wire pass_hit = pass_request & st_d2[1] & st_d2[0] & gt10;
	wire rs  = ~st_d1[1] & st_d1[0] & ~st_d2[0];
	wire r5  = st_d1[1] & ~st_d1[0] & st_d2[0];
	wire r60 = st_d1[1] & st_d1[0] & ~st_d2[1];
	wire r10 = pass_hit | rs;

	wire z1 = ~cnt[0];
	wire z2 = ~cnt[1] & ~cnt[0];
	wire z3 = ~cnt[2] & z2;
	wire z4 = ~cnt[3] & z3;
	wire z5 = ~cnt[4] & z4;

	wire dec1 = ~(cnt[1] ^ cnt[0]);
	wire dec2 = cnt[2] ^ z2;
	wire dec3 = cnt[3] ^ z3;
	wire dec4 = cnt[4] ^ z4;
	wire dec5 = cnt[5] ^ z5;

	wire n0 = r5 | (z1 & ~r10 & ~r60);
	wire n1 = r10 | (dec1 & ~r60 & ~r5);
	wire n2 = r60 | r5 | (dec2 & ~r10);
	wire n3 = r10 | r60 | (dec3 & ~r5);
	wire n4 = r60 | (dec4 & ~r10 & ~r5);
	wire n5 = r60 | (dec5 & ~r10 & ~r5);

	wire ns1 = (~state[1] & state[0] & c3) | (state[1] & (state[0] | ~c3));
	wire ns0 = ~state[1] | (state[0] ^ c3);

	always @(posedge clk or negedge rst_n)
	begin
		if (!rst_n)
		begin
			state <= idle;
			st_d1 <= idle;
			st_d2 <= idle;
		end
		else
		begin
			state <= {ns1, ns0};
			st_d1 <= state;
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
