`timescale 1ns/1ns

// Asynchronous FIFO.
// The 16-deep case uses Gray counters whose state bits also address the memory.
// The low read pointer bits are stored inverted, so the pointer comparisons
// need no extra inverters. The read decoder is not gated by the read enable.
// The full/empty flags are registered, and each flag flop doubles as the second
// synchronizer stage of the pointer it compares.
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

	reg full_q, empty_q;
	reg [WIDTH-1:0] rdata_q;
	assign wfull  = full_q;
	assign rempty = empty_q;
	assign rdata  = rdata_q;

	// ---------------- write pointer: Gray count w, helper wh = binary bit 1
	reg  [4:0] w, wptr, rbuf;
	reg        wh;
	wire       wen   = winc & ~full_q;
	wire       wh1_n = ~(wen & wh);
	wire       wh0_n = ~(wen & wh1_n);
	wire [3:0] wlo, whi;
	wire [15:0] we_n;
	assign wlo[0] = ~(wh0_n | w[0]);
	assign wlo[1] = ~(wh0_n | wlo[0]);
	assign wlo[3] = ~(wh1_n | w[0]);
	assign wlo[2] = ~(wh1_n | wlo[3]);
	wire       w1_n  = ~w[1];
	assign whi[0] = ~(w[1] | w[2]);
	assign whi[1] = ~(w[2] | whi[0]);
	assign whi[3] = ~(w[1] | whi[0]);
	assign whi[2] = ~(w1_n | whi[1]);
	wire       wt2_n = ~(wlo[3] & w[1]);

	// wh1_n equals ~wh whenever wen is high
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			w[0] <= 1'b0;
			wh   <= 1'b0;
		end else if (wen) begin
			w[0] <= wh1_n;
			wh   <= w[0];
		end
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[1] <= 1'b0;
		else if (wlo[1]) w[1] <= w1_n;
	// whi[1] equals ~w[2] whenever w[1] is high
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[2] <= 1'b0;
		else if (!wt2_n) w[2] <= whi[1];
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[3] <= 1'b0;
		else if (!we_n[15]) w[3] <= ~w[4];
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[4] <= 1'b0;
		else if (!we_n[3]) w[4] <= w[3];

	// ---------------- read pointer: same count, all bits but r[3] inverted
	reg  [4:0] r, rptr, wbuf;
	reg        rh;
	wire       ren  = rinc & ~empty_q;
	wire       rh_n = ~rh;
	wire       r1_n = ~r[1];
	wire [3:0] rlo, rhi;
	wire [15:0] rs_n;
	assign rlo[2] = ~(r[0] | rh);
	assign rlo[1] = ~(r[0] | rlo[2]);
	assign rlo[3] = ~(rh | rlo[2]);
	assign rlo[0] = ~(rh_n | rlo[1]);
	assign rhi[2] = ~(r[1] | r[2]);
	assign rhi[3] = ~(r[2] | rhi[2]);
	assign rhi[1] = ~(r[1] | rhi[2]);
	assign rhi[0] = ~(r1_n | rhi[3]);
	wire       rt1_n = ~(ren & rlo[1]);
	wire       rc_n  = ~(ren & rlo[3]);
	wire       rt2   = ~(rc_n | r[1]);
	wire       rt3   = ~(rc_n | r1_n);

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			r[0] <= 1'b1;
			rh   <= 1'b1;
		end else if (ren) begin
			r[0] <= rh_n;
			rh   <= r[0];
		end
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[1] <= 1'b1;
		else if (!rt1_n) r[1] <= r1_n;
	// rhi[2] equals ~r[2] whenever r[1] is low
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[2] <= 1'b1;
		else if (rt2) r[2] <= rhi[2];
	// the two top bits step together as a two-bit Johnson counter
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			r[3] <= 1'b0;
			r[4] <= 1'b1;
		end else if (rt3) begin
			r[3] <= r[4];
			r[4] <= ~r[3];
		end

	// ---------------- pointer crossing and flags
	// a flag is set when both operands are complementary in every bit
	wire [4:0] ex = {r[4], ~r[3], r[2:0]};
	wire [4:0] fx = {~w[4], w[3:0]};
	wire empty_d = (&(~(ex & wbuf))) & (&(ex | wbuf));
	wire full_d  = (&(~(fx & rbuf))) & (&(fx | rbuf));

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			wptr   <= 5'b00000;
			rbuf   <= 5'b10111;
			full_q <= 1'b0;
		end else begin
			wptr   <= w;
			rbuf   <= rptr;
			full_q <= full_d;
		end
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rptr    <= 5'b10111;
			wbuf    <= 5'b00000;
			empty_q <= 1'b1;
		end else begin
			rptr    <= r;
			wbuf    <= wptr;
			empty_q <= empty_d;
		end

	// ---------------- storage
	wire [16*WIDTH-1:0] q;
	for (i = 0; i < 16; i = i + 1) begin : word
		reg [WIDTH-1:0] m;
		assign we_n[i] = ~(whi[i/4] & wlo[i%4]);
		assign rs_n[i] = ~(rhi[i/4] & rlo[i%4]);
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
