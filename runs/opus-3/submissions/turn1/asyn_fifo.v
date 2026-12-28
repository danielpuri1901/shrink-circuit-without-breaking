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

// Binary addresses (toggle flops) and registered gray pointers.
// Gray bit i only changes when binary bit i rises, so it can be loaded
// with ~bin[i+1] while bin[i] is high and simply held otherwise.
// The two top gray bits form a small Johnson pair, so no wrap bit is needed.
reg [ADDR_WIDTH-1:0] wb;
reg [ADDR_WIDTH-1:0] rb;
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
wire we1 = ~(wstall | ~wb[0]);
wire we0 = ~(wstall |  wb[0]);
wire [3:0] wpn;
assign wpn[0] = ~(we0 & ~wb[1]);
assign wpn[1] = ~(we1 & ~wb[1]);
assign wpn[2] = ~(we0 &  wb[1]);
assign wpn[3] = ~(we1 &  wb[1]);

always @(posedge wclk or negedge wrstn)
	if (~wrstn) wb[0] <= 1'b0;
	else if (wstall) wb[0] <= wb[0];
	else wb[0] <= ~wb[0];

always @(posedge wclk or negedge wrstn)
	if (~wrstn) wb[1] <= 1'b0;
	else if (we1) wb[1] <= ~wb[1];

// ---------------- read side control ----------------
wire ren;
assign ren = rinc & !rempty;
wire rc1n = ~(ren & rb[0]);
wire rc2  = ~(rc1n | ~rb[1]);
wire [3:0] rpn;
assign rpn[0] = ~(~rb[1] & ~rb[0]);
assign rpn[1] = ~(~rb[1] &  rb[0]);
assign rpn[2] = ~( rb[1] & ~rb[0]);
assign rpn[3] = ~( rb[1] &  rb[0]);

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rb[0] <= 1'b0;
	else if (!rempty && rinc) rb[0] <= ~rb[0];

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rb[1] <= 1'b0;
	else if (rc1n) rb[1] <= rb[1];
	else rb[1] <= ~rb[1];

genvar i, k, b;
generate
	if (ADDR_WIDTH > 2) begin : g_bit2
		always @(posedge wclk or negedge wrstn)
			if (~wrstn) wb[2] <= 1'b0;
			else if (wpn[3]) wb[2] <= wb[2];
			else wb[2] <= ~wb[2];

		always @(posedge rclk or negedge rrstn)
			if (~rrstn) rb[2] <= 1'b0;
			else if (rc2) rb[2] <= ~rb[2];
	end

	for (i = 3; i < ADDR_WIDTH; i = i + 1) begin : g_bit
		wire wt  = ~wpn[3] & (&wb[i-1:2]);
		wire rtn = ~(rc2 & (&rb[i-1:2]));

		always @(posedge wclk or negedge wrstn)
			if (~wrstn) wb[i] <= 1'b0;
			else if (wt) wb[i] <= ~wb[i];

		always @(posedge rclk or negedge rrstn)
			if (~rrstn) rb[i] <= 1'b0;
			else if (rtn) rb[i] <= rb[i];
			else rb[i] <= ~rb[i];
	end

	for (i = 0; i < ADDR_WIDTH-1; i = i + 1) begin : g_gray
		always @(posedge wclk or negedge wrstn)
			if (~wrstn) wptr[i] <= 1'b0;
			else if (wb[i]) wptr[i] <= ~wb[i+1];

		always @(posedge rclk or negedge rrstn)
			if (~rrstn) rptr[i] <= 1'b0;
			else if (rb[i]) rptr[i] <= ~rb[i+1];
	end
endgenerate

always @(posedge wclk or negedge wrstn)
	if (~wrstn) wptr[ADDR_WIDTH-1] <= 1'b0;
	else if (wb[ADDR_WIDTH-1]) wptr[ADDR_WIDTH-1] <= ~wptr[ADDR_WIDTH];

always @(posedge wclk or negedge wrstn)
	if (~wrstn) wptr[ADDR_WIDTH] <= 1'b0;
	else if (wb[ADDR_WIDTH-1]) wptr[ADDR_WIDTH] <= wptr[ADDR_WIDTH];
	else wptr[ADDR_WIDTH] <= wptr[ADDR_WIDTH-1];

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rptr[ADDR_WIDTH-1] <= 1'b0;
	else if (rb[ADDR_WIDTH-1]) rptr[ADDR_WIDTH-1] <= ~rptr[ADDR_WIDTH];

always @(posedge rclk or negedge rrstn)
	if (~rrstn) rptr[ADDR_WIDTH] <= 1'b0;
	else if (rb[ADDR_WIDTH-1]) rptr[ADDR_WIDTH] <= rptr[ADDR_WIDTH];
	else rptr[ADDR_WIDTH] <= rptr[ADDR_WIDTH-1];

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
wire [DEPTH-1:0] rsel;
wire [DEPTH*WIDTH-1:0] masked;

generate
	for (k = 0; k < DEPTH; k = k + 1) begin : g_word
		wire wqn = ~((wb >> 2) == (k / 4));
		wire rqn = ~((rb >> 2) == (k / 4));
		wire wsel = ~(wpn[k % 4] | wqn);
		reg [WIDTH-1:0] word;

		assign rsel[k] = ~(rpn[k % 4] | rqn);

		always @(posedge wclk)
			if (wsel) word <= wdata;

		for (b = 0; b < WIDTH; b = b + 1) begin : g_mask
			assign masked[b*DEPTH + k] = word[b] & rsel[k];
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
