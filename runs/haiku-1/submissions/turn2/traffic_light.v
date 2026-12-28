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
	reg       ch;    // a phase change is pending (next phase = nx(lt))

	wire gt10 = cnt[5] | cnt[4] | (cnt[3] & (cnt[2] | (cnt[1] & cnt[0])));
	wire pc   = pass_request & (lt == s3_green) & gt10;
	wire go   = (lt == idle) ? cnt[0] : (cnt == 6'd2);

	wire       lg = lt[1] & lt[0];
	wire [1:0] nx = {lt[0], ~lg};
	// reload values for the phase being entered: red -> 10, green -> 60, yellow -> 5
	wire [5:0] ld = {lt[0] & ~lt[1], lt[0] & ~lt[1], ~lg, lt[0], ~lt[0], lg};

	always @(posedge clk or negedge rst_n)
		if (!rst_n) begin
			lt  <= idle;
			ch  <= 1'b0;
			cnt <= 6'd10;
		end
		else begin
			lt  <= ch ? nx : lt;
			ch  <= ~ch & go;
			cnt <= ch ? ld : (pc ? 6'd10 : cnt - 6'd1);
		end

	always @(*) begin
		red    = (lt == s1_red);
		yellow = (lt == s2_yellow);
		green  = (lt == s3_green);
	end

	assign clock = {2'b00, cnt};

endmodule
