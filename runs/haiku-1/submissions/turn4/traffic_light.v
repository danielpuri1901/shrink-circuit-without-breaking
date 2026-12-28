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

	reg [5:0] cnt;   // counter, never exceeds 60
	reg [1:0] lt;    // phase code driving the lights

	wire p    = lt[1];
	wire q    = lt[0];
	wire pq   = p & q;
	wire isid = ~(p | q);
	wire gt10 = cnt[5] | cnt[4] | (cnt[3] & (cnt[2] | (cnt[1] & cnt[0])));
	wire pc   = pass_request & pq & gt10;
	wire z4   = ~(cnt[5] | cnt[4] | cnt[3] | cnt[2]);
	wire tr   = ~cnt[1] & (cnt[0] ? z4 : isid);

	// decrement by one
	wire d0 = ~cnt[0];
	wire d1 = cnt[1] ^ ~cnt[0];
	wire z2 = ~cnt[1] & ~cnt[0];
	wire d2 = cnt[2] ^ z2;
	wire z3 = z2 & ~cnt[2];
	wire d3 = cnt[3] ^ z3;
	wire z4b = z3 & ~cnt[3];
	wire d4 = cnt[4] ^ z4b;
	wire z5 = z4b & ~cnt[4];
	wire d5 = cnt[5] ^ z5;

	wire gsel = ~p & q;   // entering green

	wire n5 = tr ? gsel : (~pc & d5);
	wire n4 = tr ? gsel : (~pc & d4);
	wire n3 = tr ? ~pq  : (pc | d3);
	wire n2 = tr ? q    : (~pc & d2);
	wire n1 = tr ? ~q   : (pc | d1);
	wire n0 = tr ? pq   : (~pc & d0);

	wire np = tr ? q  : p;
	wire nq = tr ? ~pq : q;

	always @(posedge clk or negedge rst_n)
		if (!rst_n) begin
			lt  <= idle;
			cnt <= 6'd10;
		end
		else begin
			lt  <= {np, nq};
			cnt <= {n5, n4, n3, n2, n1, n0};
		end

	always @(*) begin
		red    = ~p & q;
		yellow = p & ~q;
		green  = pq;
	end

	assign clock = {2'b00, cnt};

endmodule
