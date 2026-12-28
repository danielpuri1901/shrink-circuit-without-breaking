`timescale 1ns/1ns

// Asynchronous FIFO.
// The 16-deep case uses Gray pointers. The two low address bits are kept as a
// 4-phase ring, which feeds the memory decoders directly.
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

	// ---------------- write pointer: one-cold phase ring, Gray bits 4..1
	reg  [3:0] wpn;
	reg        w1, w2, w3, w4;
	reg  [4:0] wptr, rbuf;
	wire       wen_n = ~winc | full_q;
	wire       w0    = ~(wpn[1] & wpn[2]);
	wire [3:0] wlo   = ~wpn & {4{~wen_n}};
	wire [3:0] whi   = {~w1 & w2, w1 & w2, w1 & ~w2, ~w1 & ~w2};
	wire [15:0] we_n;
	wire       wt2_n = ~wlo[3] | ~w1;

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) wpn <= 4'b1110;
		else if (!wen_n) wpn <= {wpn[2:0], wpn[3]};
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w1 <= 1'b0;
		else if (wlo[1]) w1 <= ~w1;
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w2 <= 1'b0;
		else if (!wt2_n) w2 <= ~w2;
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w3 <= 1'b0;
		else if (!we_n[15]) w3 <= ~w4;
	always @(posedge wclk or negedge wrstn)
		if (~wrstn) w4 <= 1'b0;
		else if (!we_n[3]) w4 <= w3;

	// ---------------- read pointer: one-hot phase ring, top bit inverted
	reg  [3:0] rp;
	reg        r1, r2, r3, r4i;
	reg  [4:0] rptr, wbuf;
	wire       ren   = rinc & ~empty_q;
	wire       r0_n  = ~(rp[1] | rp[2]);
	wire [3:0] rhi   = {~r1 & r2, r1 & r2, r1 & ~r2, ~r1 & ~r2};
	wire [15:0] rs_n;
	wire       rt1_n = ~ren | ~rp[1];
	wire       rc    = ren & rp[3];
	wire       rt2   = rc & r1;
	wire       rt3   = rc & ~r1;

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) rp <= 4'b0001;
		else if (ren) rp <= {rp[2:0], rp[3]};
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r1 <= 1'b0;
		else if (!rt1_n) r1 <= ~r1;
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) r2 <= 1'b0;
		else if (rt2) r2 <= ~r2;
	// the two top bits step together as a two-bit Johnson counter
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			r3  <= 1'b0;
			r4i <= 1'b1;
		end else if (rt3) begin
			r3  <= r4i;
			r4i <= ~r3;
		end

	// ---------------- pointer crossing and flags
	// a flag is set when both operands are complementary in every bit
	wire [4:0] ex = {r4i, ~r3, ~r2, ~r1, r0_n};
	wire [4:0] fx = {~w4, w3, ~w2, ~w1, w0};
	wire empty_d = (&(~(ex & wbuf))) & (&(ex | wbuf));
	wire full_d  = (&(~(fx & rbuf))) & (&(fx | rbuf));

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			wptr   <= 5'b00000;
			rbuf   <= 5'b10001;
			full_q <= 1'b0;
		end else begin
			wptr   <= {w4, w3, w2, w1, w0};
			rbuf   <= rptr;
			full_q <= full_d;
		end
	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rptr    <= 5'b10001;
			wbuf    <= 5'b00000;
			empty_q <= 1'b1;
		end else begin
			rptr    <= {r4i, r3, r2, r1, r0_n};
			wbuf    <= wptr;
			empty_q <= empty_d;
		end

	// ---------------- storage
	wire [16*WIDTH-1:0] q;
	for (i = 0; i < 16; i = i + 1) begin : word
		reg [WIDTH-1:0] m;
		assign we_n[i] = ~whi[i/4] | ~wlo[i%4];
		assign rs_n[i] = ~rhi[i/4] | ~rp[i%4];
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
