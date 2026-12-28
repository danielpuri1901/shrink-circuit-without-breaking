`timescale 1ns/1ns

/**************************************AFIFO*****************************************/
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

wire wen = ~(~winc | wfull);
wire ren = ~(~rinc | rempty);

reg [WIDTH-1:0] rdata_q;
assign rdata = rdata_q;

genvar i, b;
generate
if (DEPTH == 16 && ADDR_WIDTH == 4) begin : g16

	// Pointers: Gray count plus one-hot (active low) word select.
	// Two extra state bits (b1, b3) make each pointer half a 2-bit Johnson
	// counter, so the word-select decoder also provides the count enables.

	// ---------------- write pointer: selects gated by wen ----------------
	reg wg0, wg1, wg2, wg3, wg4, wb1, wb3;

	wire wx1n = ~(wen & wb1);
	wire wx0n = ~(wen & wx1n);
	wire [3:0] wh;
	assign wh[0] = ~(wx0n | wg0);
	assign wh[1] = ~(wx0n | wh[0]);
	assign wh[3] = ~(wx1n | wg0);
	assign wh[2] = ~(wx1n | wh[3]);

	wire wb3n = ~wb3;
	wire [3:0] wk;
	assign wk[0] = ~(wb3 | wg2);
	assign wk[1] = ~(wb3 | wk[0]);
	assign wk[3] = ~(wg2 | wk[0]);
	assign wk[2] = ~(wb3n | wk[3]);

	wire [15:0] wsel_n = ~{ {4{wk[3]}} & wh, {4{wk[2]}} & wh,
	                        {4{wk[1]}} & wh, {4{wk[0]}} & wh };
	wire [4:0]  wgray  = {wg4, wg3, wg2, wg1, wg0};

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			wg0 <= 1'b0;
			wb1 <= 1'b0;
		end
		else if (wen) begin
			wg0 <= wx1n;
			wb1 <= wg0;
		end

	always @(posedge wclk or negedge wrstn)
		if (~wrstn)
			wg1 <= 1'b0;
		else if (wh[1])
			wg1 <= ~wg1;

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			wg2 <= 1'b0;
			wb3 <= 1'b0;
		end
		else if (wh[3]) begin
			wg2 <= wb3n;
			wb3 <= wg2;
		end

	always @(posedge wclk or negedge wrstn)
		if (~wrstn)
			wg3 <= 1'b0;
		else if (~wsel_n[7])
			wg3 <= ~wg4;

	always @(posedge wclk or negedge wrstn)
		if (~wrstn)
			wg4 <= 1'b0;
		else if (~wsel_n[15])
			wg4 <= wg3;

	// ---------------- read pointer: selects not gated by ren -------------
	// rdata has its own enable, so the selects come straight from registers
	// with equal depth, which keeps the read mux free of extra inverters.
	reg rg0, rg1, rg2, rg3, rg4, rb1, rb3;

	wire rb1n = ~rb1;
	wire rg0n = ~rg0;
	wire [3:0] rh;
	assign rh[0] = ~(rb1  | rg0);
	assign rh[1] = ~(rb1  | rg0n);
	assign rh[2] = ~(rb1n | rg0n);
	assign rh[3] = ~(rb1n | rg0);

	wire rb3n = ~rb3;
	wire rg2n = ~rg2;
	wire [3:0] rk;
	assign rk[0] = ~(rb3  | rg2);
	assign rk[1] = ~(rb3  | rg2n);
	assign rk[2] = ~(rb3n | rg2n);
	assign rk[3] = ~(rb3n | rg2);

	wire [15:0] rsel_n = ~{ {4{rk[3]}} & rh, {4{rk[2]}} & rh,
	                        {4{rk[1]}} & rh, {4{rk[0]}} & rh };
	wire [4:0]  rgray  = {rg4, rg3, rg2, rg1, rg0};

	wire re1_n = ~(rh[1] & ren);
	wire re3   = rh[3] & ren;
	wire re7_n  = ~(rk[1] & re3);
	wire re15_n = ~(rk[3] & re3);

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rg0 <= 1'b0;
			rb1 <= 1'b0;
		end
		else if (ren) begin
			rg0 <= rb1n;
			rb1 <= rg0;
		end

	always @(posedge rclk or negedge rrstn)
		if (~rrstn)
			rg1 <= 1'b0;
		else if (~re1_n)
			rg1 <= ~rg1;

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rg2 <= 1'b0;
			rb3 <= 1'b0;
		end
		else if (re3) begin
			rg2 <= rb3n;
			rb3 <= rg2;
		end

	always @(posedge rclk or negedge rrstn)
		if (~rrstn)
			rg3 <= 1'b0;
		else if (~re7_n)
			rg3 <= ~rg4;

	always @(posedge rclk or negedge rrstn)
		if (~rrstn)
			rg4 <= 1'b0;
		else if (~re15_n)
			rg4 <= rg3;

	// The second synchronizer stage is merged with the flag compare:
	// each flag is registered from the values the compare inputs would take.
	reg [4:0] wptr, rptr, wptr_buff, rptr_buff;
	reg full_q, empty_q;
	assign wfull  = full_q;
	assign rempty = empty_q;

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			wptr      <= 5'd0;
			rptr_buff <= 5'd0;
			full_q    <= 1'b0;
		end
		else begin
			wptr      <= wgray;
			rptr_buff <= rptr;
			full_q    <= (wgray == {~rptr_buff[4:3], rptr_buff[2:0]});
		end

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rptr      <= 5'd0;
			wptr_buff <= 5'd0;
			empty_q   <= 1'b1;
		end
		else begin
			rptr      <= rgray;
			wptr_buff <= wptr;
			empty_q   <= (rgray == wptr_buff);
		end

	// Storage
	wire [16*WIDTH-1:0] mem;
	for (i = 0; i < 16; i = i + 1) begin : word
		reg [WIDTH-1:0] q;
		always @(posedge wclk)
			if (~wsel_n[i])
				q <= wdata;
		assign mem[i*WIDTH +: WIDTH] = q;
	end

	// AND-OR read mux; the last AND is the synchronous clear of rdata
	for (b = 0; b < WIDTH; b = b + 1) begin : rbit
		wire [15:0] col;
		for (i = 0; i < 16; i = i + 1) begin : c
			assign col[i] = mem[i*WIDTH + b];
		end
		wire [15:0] l1 = ~(col | rsel_n);
		wire [7:0]  l2 = ~(l1[7:0] | l1[15:8]);
		wire [3:0]  l3 = ~(l2[3:0] & l2[7:4]);
		wire [1:0]  l4 = ~(l3[1:0] | l3[3:2]);
		always @(posedge rclk)
			if (ren) begin
				if (l4[1])
					rdata_q[b] <= l4[0];
				else
					rdata_q[b] <= 1'b0;
			end
	end

end
else begin : gen

	reg [WIDTH-1:0] mem [0:DEPTH-1];
	reg [ADDR_WIDTH:0] waddr_bin, raddr_bin;
	reg [ADDR_WIDTH:0] wptr, rptr;
	reg [ADDR_WIDTH:0] wptr_buff, wptr_syn, rptr_buff, rptr_syn;

	assign wfull  = (wptr == {~rptr_syn[ADDR_WIDTH:ADDR_WIDTH-1], rptr_syn[ADDR_WIDTH-2:0]});
	assign rempty = (rptr == wptr_syn);

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			waddr_bin <= 'd0;
			wptr      <= 'd0;
			rptr_buff <= 'd0;
			rptr_syn  <= 'd0;
		end
		else begin
			if (wen)
				waddr_bin <= waddr_bin + 1'd1;
			wptr      <= waddr_bin ^ (waddr_bin >> 1);
			rptr_buff <= rptr;
			rptr_syn  <= rptr_buff;
		end

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			raddr_bin <= 'd0;
			rptr      <= 'd0;
			wptr_buff <= 'd0;
			wptr_syn  <= 'd0;
		end
		else begin
			if (ren)
				raddr_bin <= raddr_bin + 1'd1;
			rptr      <= raddr_bin ^ (raddr_bin >> 1);
			wptr_buff <= wptr;
			wptr_syn  <= wptr_buff;
		end

	always @(posedge wclk)
		if (wen)
			mem[waddr_bin[ADDR_WIDTH-1:0]] <= wdata;

	always @(posedge rclk)
		if (ren)
			rdata_q <= mem[raddr_bin[ADDR_WIDTH-1:0]];

end
endgenerate

endmodule
