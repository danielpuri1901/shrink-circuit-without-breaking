`timescale 1ns/1ns

// Asynchronous FIFO.
// The 16-deep case uses Gray counters whose state bits also address the memory.
// The full/empty flags are registered, and each flag flop doubles as the second
// synchronizer stage of the pointer it compares. Each flag is held as two
// active-low halves ("no bit pair is 11" and "no bit pair is 00").
// Other depths use the generic structure.
module asyn_fifo#(
	parameter	WIDTH = 8,
	parameter 	DEPTH = 16
)(
	input 					wclk	,
	input 					rclk	,
	input 					wrstn	,
	input					rrstn	,
	input 					winc	,
	input 			 		rinc	,
	input 		[WIDTH-1:0]	wdata	,

	output wire				wfull	,
	output wire				rempty	,
	output wire [WIDTH-1:0]	rdata
);

parameter ADDR_WIDTH = $clog2(DEPTH);

genvar i, b;
generate
if (DEPTH == 16 && ADDR_WIDTH == 4) begin : g16

	reg fp_n, fz_n, ep_n, ez_n;
	reg [WIDTH-1:0] rdata_q;
	wire full_q  = ~(fp_n | fz_n);
	wire empty_q = ~(ep_n | ez_n);
	assign wfull  = full_q;
	assign rempty = empty_q;
	assign rdata  = rdata_q;

	// ---------------- write pointer: Gray count w, helper wh = binary bit 1
	reg  [4:0] w, wptr, rbuf;
	reg        wh;
	wire       wen   = winc & ~full_q;
	wire       wh0   = wen & ~wh;
	wire       wh0_n = ~wen | wh;
	wire       wh1_n = ~wen | ~wh;
	wire [3:0] wlo_n = {wh1_n | w[0], wh1_n | ~w[0], wh0_n | ~w[0], wh0_n | w[0]};
	wire [3:0] whi_n = {w[1] | ~w[2], ~w[1] | ~w[2], ~w[1] | w[2], w[1] | w[2]};
	wire [15:0] we_n;
	wire       wt1   = wh0 & w[0];
	wire       wt2_n = wlo_n[3] | ~w[1];

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			w[0] <= 1'b0;
			wh   <= 1'b0;
		end else if (wen) begin
			w[0] <= ~wh;
			wh   <= w[0];
		end
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[1] <= 1'b0;
		else if (wt1) w[1] <= ~w[1];
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[2] <= 1'b0;
		else if (!wt2_n) w[2] <= ~w[2];
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[3] <= 1'b0;
		else if (!we_n[15]) w[3] <= ~w[4];
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[4] <= 1'b0;
		else if (!we_n[3]) w[4] <= w[3];

	// ---------------- read pointer: same count, top bit stored inverted
	reg  [4:0] r, rptr, wbuf;
	reg        rh;
	wire       ren   = rinc & ~empty_q;
	wire       rh0   = ren & ~rh;
	wire       rh0_n = ~ren | rh;
	wire       rh1_n = ~ren | ~rh;
	wire [3:0] rlo_n = {rh1_n | r[0], rh1_n | ~r[0], rh0_n | ~r[0], rh0_n | r[0]};
	wire [3:0] rhi_n = {r[1] | ~r[2], ~r[1] | ~r[2], ~r[1] | r[2], r[1] | r[2]};
	wire [15:0] rs_n;
	wire       rt1   = rh0 & r[0];
	wire       rt2_n = rlo_n[3] | ~r[1];

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			r[0] <= 1'b0;
			rh   <= 1'b0;
		end else if (ren) begin
			r[0] <= ~rh;
			rh   <= r[0];
		end
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[1] <= 1'b0;
		else if (rt1) r[1] <= ~r[1];
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[2] <= 1'b0;
		else if (!rt2_n) r[2] <= ~r[2];
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[3] <= 1'b0;
		else if (!rs_n[15]) r[3] <= r[4];
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[4] <= 1'b1;
		else if (!rs_n[3]) r[4] <= ~r[3];

	// ---------------- pointer crossing and flags
	// a flag is set when x and y are complementary in every bit
	wire [4:0] ex = {r[4], ~r[3:0]};
	wire [4:0] fx = {~w[4], w[3], ~w[2:0]};

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			wptr <= 5'b00000;
			rbuf <= 5'b10000;
			fp_n <= 1'b1;
			fz_n <= 1'b1;
		end else begin
			wptr <= w;
			rbuf <= rptr;
			fp_n <= |(fx & rbuf);
			fz_n <= ~(&(fx | rbuf));
		end
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rptr <= 5'b10000;
			wbuf <= 5'b00000;
			ep_n <= 1'b0;
			ez_n <= 1'b0;
		end else begin
			rptr <= r;
			wbuf <= wptr;
			ep_n <= |(ex & wbuf);
			ez_n <= ~(&(ex | wbuf));
		end

	// ---------------- storage
	wire [16*WIDTH-1:0] q;
	for (i = 0; i < 16; i = i + 1) begin : word
		reg [WIDTH-1:0] m;
		assign we_n[i] = whi_n[i/4] | wlo_n[i%4];
		assign rs_n[i] = rhi_n[i/4] | rlo_n[i%4];
		always @(posedge wclk)
			if (!we_n[i]) m <= wdata;
		assign q[i*WIDTH +: WIDTH] = m;
	end

	// ---------------- registered read, last AND done by the sync reset
	for (b = 0; b < WIDTH; b = b + 1) begin : rbit
		wire [15:0] c;
		for (i = 0; i < 16; i = i + 1) begin : col
			assign c[i] = q[i*WIDTH + b] | rs_n[i];
		end
		wire lo_ok = &c[7:0];
		wire hi_ok = &c[15:8];
		always @(posedge rclk)
			if (ren) begin
				if (lo_ok) rdata_q[b] <= hi_ok;
				else       rdata_q[b] <= 1'b0;
			end
	end

end else begin : gen

	reg [WIDTH-1:0] mem [0:DEPTH-1];
	reg [WIDTH-1:0] rdata_q;
	reg [ADDR_WIDTH:0] wbin, rbin, wptr, rptr;
	reg [ADDR_WIDTH:0] wptr_buff, wptr_syn, rptr_buff, rptr_syn;
	wire wen = winc & ~wfull;
	wire ren = rinc & ~rempty;

	assign rdata  = rdata_q;
	assign wfull  = (wptr == {~rptr_syn[ADDR_WIDTH:ADDR_WIDTH-1], rptr_syn[ADDR_WIDTH-2:0]});
	assign rempty = (rptr == wptr_syn);

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			wbin      <= 'd0;
			wptr      <= 'd0;
			rptr_buff <= 'd0;
			rptr_syn  <= 'd0;
		end else begin
			if (wen) wbin <= wbin + 1'd1;
			wptr      <= wbin ^ (wbin >> 1);
			rptr_buff <= rptr;
			rptr_syn  <= rptr_buff;
		end
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rbin      <= 'd0;
			rptr      <= 'd0;
			wptr_buff <= 'd0;
			wptr_syn  <= 'd0;
		end else begin
			if (ren) rbin <= rbin + 1'd1;
			rptr      <= rbin ^ (rbin >> 1);
			wptr_buff <= wptr;
			wptr_syn  <= wptr_buff;
		end

	always @(posedge wclk)
		if (wen) mem[wbin[ADDR_WIDTH-1:0]] <= wdata;
	always @(posedge rclk)
		if (ren) rdata_q <= mem[rbin[ADDR_WIDTH-1:0]];

end
endgenerate

endmodule
