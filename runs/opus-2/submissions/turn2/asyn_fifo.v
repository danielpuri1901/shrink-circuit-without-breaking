`timescale 1ns/1ns

// Asynchronous FIFO.
// The 16-deep case uses Gray counters whose state bits also address the memory.
// The read pointer is stored inverted (except bit 3), so the flag comparators
// and the one-hot decoders need almost no inverters.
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
	wire       wen   = ~(~winc | full_q);
	wire       wh1_n = ~(wen & wh);
	wire       wh0_n = ~(wen & wh1_n);
	wire       wl0   = ~(wh0_n | w[0]);
	wire       wl1   = ~(wh0_n | wl0);
	wire       wl3   = ~(wh1_n | w[0]);
	wire       wl2   = ~(wh1_n | wl3);
	wire       w1_n  = ~w[1];
	wire       wu0   = ~(w[1] | w[2]);
	wire       wu3   = ~(w[1] | wu0);
	wire       wu1   = ~(w[2] | wu0);
	wire       wu2   = ~(w1_n | wu1);
	wire [3:0] wlo   = {wl3, wl2, wl1, wl0};
	wire [3:0] whi   = {wu3, wu2, wu1, wu0};
	wire [15:0] we_n;
	wire       wt2_n = ~(wl3 & w[1]);
	wire       w4_n  = ~w[4];

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			w[0] <= 1'b0;
			wh   <= 1'b0;
		end else if (wen) begin
			w[0] <= wh1_n;		// equals ~wh while wen is high
			wh   <= w[0];
		end
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[1] <= 1'b0;
		else if (wl1) w[1] <= w1_n;
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[2] <= 1'b0;
		else if (!wt2_n) w[2] <= wu1;	// equals ~w[2] while w[1] is high
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[3] <= 1'b0;
		else if (!we_n[15]) w[3] <= w4_n;
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w[4] <= 1'b0;
		else if (!we_n[3]) w[4] <= w[3];

	// ---------------- read pointer: same count, all bits but r[3] inverted
	// columns 0 and 2 need no exact enable gating: rdata has its own enable
	reg  [4:0] r, rptr, wbuf;
	reg        rh;
	wire       ren   = ~(~rinc | empty_q);
	wire       rp_n  = ~(ren & rh);
	wire       rq_n  = ~(ren & r[0]);
	wire       rl1   = ~(rp_n | r[0]);
	wire       rl0   = ~(rp_n | rl1);
	wire       rl3   = ~(rq_n | rh);
	wire       rl2   = ~(rh | r[0]);
	wire       r1_n  = ~r[1];
	wire       ru2   = ~(r[1] | r[2]);
	wire       ru1   = ~(r[1] | ru2);
	wire       ru3   = ~(r[2] | ru2);
	wire       ru0   = ~(r1_n | ru3);
	wire [3:0] rlo   = {rl3, rl2, rl1, rl0};
	wire [3:0] rhi   = {ru3, ru2, ru1, ru0};
	wire [15:0] rs_n;
	wire       rt2_n = ~(rl3 & r1_n);
	wire       r3_n  = ~r[3];

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			r[0] <= 1'b1;
			rh   <= 1'b1;
		end else if (ren) begin
			r[0] <= rp_n;		// equals ~rh while ren is high
			rh   <= r[0];
		end
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[1] <= 1'b1;
		else if (rl1) r[1] <= r1_n;
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[2] <= 1'b1;
		else if (!rt2_n) r[2] <= ru2;	// equals ~r[2] while r[1] is low
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[3] <= 1'b0;
		else if (!rs_n[15]) r[3] <= r[4];
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r[4] <= 1'b1;
		else if (!rs_n[3]) r[4] <= r3_n;

	// ---------------- pointer crossing and flags
	// a flag is set when x and y are complementary in every bit
	wire [4:0] ex = {r[4], r3_n, r[2:0]};
	wire [4:0] fx = {w4_n, w[3:0]};

	wire [4:0] eg = ~(ex & wbuf);
	wire [4:0] eb = ~(ex | wbuf);
	wire e1 = ~(eb[0] | eb[1]);
	wire e2 = ~(eb[2] | eb[3]);
	wire e3 = ~(~(eg[0] & eg[1]) | ~(eg[2] & eg[3]));
	wire e4 = ~(~(e1 & e2) | ~(e3 & eg[4]));
	wire empty_d = ~(~e4 | eb[4]);

	wire [4:0] fg = ~(fx & rbuf);
	wire [4:0] fb = ~(fx | rbuf);
	wire f1 = ~(fb[0] | fb[1]);
	wire f2 = ~(fb[2] | fb[3]);
	wire f3 = ~(~(fg[0] & fg[1]) | ~(fg[2] & fg[3]));
	wire f4 = ~(~(f1 & f2) | ~(f3 & fg[4]));
	wire full_d = ~(~f4 | fb[4]);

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
