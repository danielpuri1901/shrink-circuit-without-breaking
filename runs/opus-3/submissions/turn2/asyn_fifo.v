`timescale 1ns/1ns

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

localparam N = 1 << ADDR_WIDTH;
localparam U = N / 4;

// Write address: 2-bit Johnson counter (low part) and one-cold ring (high part).
// Read address: one-hot ring that drives the read mux directly, plus a 2-bit
// Johnson counter that supplies gray bit 0.
// The registered gray pointers are derived from these, one cycle later.
reg          wq, wp;
reg [U-1:0]  wun;
reg          rq, rp;
reg [N-1:0]  ring;

reg [ADDR_WIDTH:0]   wptr;
reg [ADDR_WIDTH:0]   rptr;
reg [ADDR_WIDTH:0]   wptr_buff;
reg [ADDR_WIDTH:0]   wptr_syn;
reg [ADDR_WIDTH:0]   rptr_buff;
reg [ADDR_WIDTH:0]   rptr_syn;

assign wfull  = (wptr == {~rptr_syn[ADDR_WIDTH:ADDR_WIDTH-1], rptr_syn[ADDR_WIDTH-2:0]});
assign rempty = (rptr == wptr_syn);

// ---------------- write side control ----------------
wire wstall = ~(winc & ~wfull);
wire we0 = ~(wstall | wq);
wire we1 = ~(wstall | we0);
wire [3:0] wpn;
assign wpn[0] = ~(we0 & ~wp);
assign wpn[1] = ~(we1 & ~wp);
assign wpn[2] = ~(we1 &  wp);
assign wpn[3] = ~(we0 &  wp);

always @(posedge wclk or negedge wrstn)
	if (~wrstn) wq <= 1'b0;
	else if (wstall) wq <= wq;
	else wq <= ~wp;

always @(posedge wclk or negedge wrstn)
	if (~wrstn) wp <= 1'b0;
	else if (wstall) wp <= wp;
	else wp <= wq;

always @(posedge wclk or negedge wrstn)
	if (~wrstn) wptr[0] <= 1'b0;
	else wptr[0] <= wq;

// ---------------- read side control ----------------
wire ren = rinc & !rempty;

always @(posedge rclk or negedge rrstn)
	if (~rrstn) ring <= {{(N-1){1'b0}}, 1'b1};
	else if (ren) ring <= {ring[N-2:0], ring[N-1]};

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rq <= 1'b0;
	else if (ren) rq <= ~rp;

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rp <= 1'b0;
	else if (ren) rp <= rq;

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rptr[0] <= 1'b0;
	else rptr[0] <= rq;

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rptr[ADDR_WIDTH-1] <= 1'b0;
	else if (ring[N/2]) rptr[ADDR_WIDTH-1] <= ~rptr[ADDR_WIDTH];

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rptr[ADDR_WIDTH] <= 1'b0;
	else if (ring[0]) rptr[ADDR_WIDTH] <= rptr[ADDR_WIDTH-1];

genvar i, k, b, m;
generate
	// high part of the write address
	for (m = 0; m < U; m = m + 1) begin : g_wring
		if (m == 0) begin : g_first
			always @(posedge wclk or negedge wrstn)
				if (~wrstn) wun[m] <= 1'b0;
				else if (wpn[3]) wun[m] <= wun[m];
				else wun[m] <= wun[U-1];
		end
		else begin : g_next
			always @(posedge wclk or negedge wrstn)
				if (~wrstn) wun[m] <= 1'b1;
				else if (wpn[3]) wun[m] <= wun[m];
				else wun[m] <= wun[m-1];
		end
	end

	// middle gray bits, write side
	for (i = 1; i < ADDR_WIDTH-1; i = i + 1) begin : g_wgray
		wire [U-1:0] t;
		if (i == 1) begin : g_one
			for (m = 0; m < U; m = m + 1) begin : g_t
				assign t[m] = (m % 2 == 0) ? wun[m] : 1'b1;
			end
			always @(posedge wclk or negedge wrstn)
				if (~wrstn) wptr[i] <= 1'b0;
				else if (wp) wptr[i] <= ~(&t);
		end
		else begin : g_more
			for (m = 0; m < U; m = m + 1) begin : g_t
				assign t[m] = (((m >> (i-2)) % 4 == 1) || ((m >> (i-2)) % 4 == 2)) ? wun[m] : 1'b1;
			end
			always @(posedge wclk or negedge wrstn)
				if (~wrstn) wptr[i] <= 1'b0;
				else wptr[i] <= ~(&t);
		end
	end

	// two top gray bits, write side
	if (ADDR_WIDTH > 2) begin : g_wtop
		always @(posedge wclk or negedge wrstn)
			if (~wrstn) wptr[ADDR_WIDTH-1] <= 1'b0;
			else if (wun[U/2]) wptr[ADDR_WIDTH-1] <= wptr[ADDR_WIDTH-1];
			else wptr[ADDR_WIDTH-1] <= ~wptr[ADDR_WIDTH];

		always @(posedge wclk or negedge wrstn)
			if (~wrstn) wptr[ADDR_WIDTH] <= 1'b0;
			else if (wun[0]) wptr[ADDR_WIDTH] <= wptr[ADDR_WIDTH];
			else wptr[ADDR_WIDTH] <= wptr[ADDR_WIDTH-1];
	end
	else begin : g_wtop_small
		always @(posedge wclk or negedge wrstn)
			if (~wrstn) wptr[ADDR_WIDTH-1] <= 1'b0;
			else if (wp) wptr[ADDR_WIDTH-1] <= ~wptr[ADDR_WIDTH];

		always @(posedge wclk or negedge wrstn)
			if (~wrstn) wptr[ADDR_WIDTH] <= 1'b0;
			else if (wp) wptr[ADDR_WIDTH] <= wptr[ADDR_WIDTH];
			else wptr[ADDR_WIDTH] <= wptr[ADDR_WIDTH-1];
	end

	// middle gray bits, read side: each changes only on entry to a few ring states
	for (i = 1; i < ADDR_WIDTH-1; i = i + 1) begin : g_rgray
		if (i == ADDR_WIDTH-2) begin : g_last
			wire hold = ~(ring[N/4] | ring[3*N/4]);
			always @(posedge rclk or negedge rrstn)
				if (~rrstn) rptr[i] <= 1'b0;
				else if (hold) rptr[i] <= rptr[i];
				else rptr[i] <= ring[N/4];
		end
		else begin : g_mid
			wire [N-1:0] up;
			wire [N-1:0] dn;
			for (m = 0; m < N; m = m + 1) begin : g_ud
				assign up[m] = (m % (4 << i) == (1 << i)) ? ring[m] : 1'b0;
				assign dn[m] = (m % (4 << i) == (3 << i)) ? ring[m] : 1'b0;
			end
			wire upn = ~(|up);
			wire dnn = ~(|dn);
			wire en  = ~(upn & dnn);
			always @(posedge rclk or negedge rrstn)
				if (~rrstn) rptr[i] <= 1'b0;
				else if (en) rptr[i] <= dnn;
		end
	end
endgenerate

// ---------------- pointer synchronizers ----------------
always @(posedge wclk or negedge wrstn) begin 
	if (~wrstn) begin
		rptr_buff <= 'd0;
		rptr_syn  <= 'd0;
	end 
	else begin
		rptr_buff <= rptr;
		rptr_syn  <= rptr_buff;
	end
end

always @(posedge rclk or negedge rrstn) begin 
	if (~rrstn) begin
		wptr_buff <= 'd0;
		wptr_syn  <= 'd0;
	end 
	else begin
		wptr_buff <= wptr;
		wptr_syn  <= wptr_buff;
	end
end

// ---------------- storage ----------------
wire [DEPTH*WIDTH-1:0] masked;

generate
	for (k = 0; k < DEPTH; k = k + 1) begin : g_word
		wire wsel = ~(wpn[k % 4] | wun[k / 4]);
		reg [WIDTH-1:0] word;

		always @(posedge wclk)
			if (wsel) word <= wdata;

		for (b = 0; b < WIDTH; b = b + 1) begin : g_mask
			assign masked[b*DEPTH + k] = word[b] & ring[k];
		end
	end

	// The last OR of each read mux is the synchronous set of the output flop.
	for (b = 0; b < WIDTH; b = b + 1) begin : g_out
		wire lo = |masked[b*DEPTH + DEPTH/2 - 1 : b*DEPTH];
		wire hi = |masked[b*DEPTH + DEPTH - 1 : b*DEPTH + DEPTH/2];
		reg q;
		always @(posedge rclk)
			if (ren) begin
				if (hi) q <= 1'b1;
				else    q <= lo;
			end
		assign rdata[b] = q;
	end
endgenerate

endmodule
