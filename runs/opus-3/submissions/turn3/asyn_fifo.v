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

// Some gray pointer bits are stored inverted, so that both flags become
// "all stored bits differ". A 1 in these masks marks an inverted bit; the
// mask is also the reset value of the register.
localparam [ADDR_WIDTH:0] WI  = ~((ADDR_WIDTH > 2) ? 3 : 1);
localparam [ADDR_WIDTH:0] WSI = WI ^ (1 << ADDR_WIDTH);
localparam [ADDR_WIDTH:0] RI  = ~WSI;
localparam [ADDR_WIDTH:0] RSI = RI ^ (1 << (ADDR_WIDTH-1));

// Write address: one-hot ring (low part) and one-cold ring (high part).
// Read address: one-hot ring, plus an inverted 2-bit Johnson counter.
reg [3:0]    wr;
reg [U-1:0]  wun;
reg          rqn, rpn;
reg [N-1:0]  ring;

reg [ADDR_WIDTH:0]   wptr;
reg [ADDR_WIDTH:0]   rptr;
reg [ADDR_WIDTH:0]   wptr_buff;
reg [ADDR_WIDTH:0]   wptr_syn;
reg [ADDR_WIDTH:0]   rptr_buff;
reg [ADDR_WIDTH:0]   rptr_syn;

// all bits differ: for each bit, at least one is high and not both are high
assign wfull  = &{(wptr | rptr_syn), ~(wptr & rptr_syn)};
assign rempty = &{(rptr | wptr_syn), ~(rptr & wptr_syn)};

// ---------------- write side control ----------------
wire wen = winc & ~wfull;
wire [3:0] wpn = ~({4{wen}} & wr);

always @(posedge wclk or negedge wrstn)
	if (~wrstn) wr <= 4'b0001;
	else if (wen) wr <= {wr[2:0], wr[3]};

// gray bit 0 is high for low states 1 and 2
always @(posedge wclk or negedge wrstn)
	if (~wrstn) wptr[0] <= 1'b0;
	else if (~wr[2]) wptr[0] <= wr[1];

// two top gray bits, both inverted
always @(posedge wclk or negedge wrstn)
	if (~wrstn) wptr[ADDR_WIDTH] <= 1'b1;
	else if (ADDR_WIDTH > 2 ? ~wun[0] : wr[0])
		wptr[ADDR_WIDTH] <= wptr[ADDR_WIDTH-1];

always @(posedge wclk or negedge wrstn)
	if (~wrstn) wptr[ADDR_WIDTH-1] <= 1'b1;
	else if (ADDR_WIDTH > 2 ? ~wun[U/2] : wr[2])
		wptr[ADDR_WIDTH-1] <= ~wptr[ADDR_WIDTH];

// ---------------- read side control ----------------
wire ren = rinc & ~rempty;

always @(posedge rclk or negedge rrstn)
	if (~rrstn) ring <= {{(N-1){1'b0}}, 1'b1};
	else if (ren) ring <= {ring[N-2:0], ring[N-1]};

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rqn <= 1'b1;
	else if (ren) rqn <= ~rpn;

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rpn <= 1'b1;
	else if (ren) rpn <= rqn;

// gray bit 0, inverted
always @(posedge rclk or negedge rrstn)
	if (~rrstn) rptr[0] <= 1'b1;
	else rptr[0] <= rqn;

// two top gray bits: the upper one is inverted
always @(posedge rclk or negedge rrstn)
	if (~rrstn) rptr[ADDR_WIDTH-1] <= 1'b0;
	else if (ring[N/2]) rptr[ADDR_WIDTH-1] <= rptr[ADDR_WIDTH];

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rptr[ADDR_WIDTH] <= 1'b1;
	else if (ring[0]) rptr[ADDR_WIDTH] <= ~rptr[ADDR_WIDTH-1];

genvar i, k, b, m;
generate
	// high part of the write address
	for (m = 0; m < U; m = m + 1) begin : g_wring
		if (m == 0) begin : g_first
			always @(posedge wclk or negedge wrstn)
				if (~wrstn) wun[m] <= 1'b0;
				else if (~wpn[3]) wun[m] <= wun[U-1];
		end
		else begin : g_next
			always @(posedge wclk or negedge wrstn)
				if (~wrstn) wun[m] <= 1'b1;
				else if (~wpn[3]) wun[m] <= wun[m-1];
		end
	end

	// middle gray bits, write side
	for (i = 1; i < ADDR_WIDTH-1; i = i + 1) begin : g_wgray
		if (i == 1) begin : g_one
			wire [U-1:0] t;
			for (m = 0; m < U; m = m + 1) begin : g_t
				assign t[m] = (m % 2 == 0) ? wun[m] : 1'b1;
			end
			always @(posedge wclk or negedge wrstn)
				if (~wrstn) wptr[i] <= 1'b0;
				else if (wr[2]) wptr[i] <= ~(&t);
		end
		else if (U == 4) begin : g_four
			// inverted: low for high states 1 and 2
			always @(posedge wclk or negedge wrstn)
				if (~wrstn) wptr[i] <= 1'b1;
				else if (wun[2]) wptr[i] <= wun[1];
		end
		else begin : g_more
			wire [U-1:0] t;
			for (m = 0; m < U; m = m + 1) begin : g_t
				assign t[m] = (((m >> (i-2)) % 4 == 1) || ((m >> (i-2)) % 4 == 2)) ? wun[m] : 1'b1;
			end
			always @(posedge wclk or negedge wrstn)
				if (~wrstn) wptr[i] <= 1'b1;
				else wptr[i] <= &t;
		end
	end

	// middle gray bits, read side
	for (i = 1; i < ADDR_WIDTH-1; i = i + 1) begin : g_rgray
		if (i == 1) begin : g_one
			// inverted; toggles once every four reads
			reg h;
			always @(posedge rclk or negedge rrstn)
				if (~rrstn) h <= 1'b1;
				else if (rpn) h <= rptr[i];
			always @(posedge rclk or negedge rrstn)
				if (~rrstn) rptr[i] <= 1'b1;
				else if (~rpn) rptr[i] <= ~h;
		end
		else if (i == ADDR_WIDTH-2) begin : g_last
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
// One top bit per direction changes polarity on the way, reusing the
// inverter that the pointer update already needs.
always @(posedge wclk or negedge wrstn) begin 
	if (~wrstn) begin
		rptr_buff <= RSI;
		rptr_syn  <= RSI;
	end 
	else begin
		rptr_buff <= {rptr[ADDR_WIDTH], ~rptr[ADDR_WIDTH-1], rptr[ADDR_WIDTH-2:0]};
		rptr_syn  <= rptr_buff;
	end
end

always @(posedge rclk or negedge rrstn) begin 
	if (~rrstn) begin
		wptr_buff <= WSI;
		wptr_syn  <= WSI;
	end 
	else begin
		wptr_buff <= {~wptr[ADDR_WIDTH], wptr[ADDR_WIDTH-1:0]};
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
