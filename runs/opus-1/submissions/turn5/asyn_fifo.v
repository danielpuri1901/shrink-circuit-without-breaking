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

	// ---------------- write pointer: selects gated by wen ----------------
	// Low half: 2-bit Johnson counter (wg0, wb1) with gated decode.
	// High half: one-hot ring wk. Gray bit 2 is carried inverted.
	reg wg0, wg1, wg3, wg4, wb1;
	reg [3:0] wk;

	wire wx1n = ~(wen & wb1);
	wire wx0n = ~(wen & wx1n);
	wire [3:0] wh;
	assign wh[0] = ~(wx0n | wg0);
	assign wh[1] = ~(wx0n | wh[0]);
	assign wh[3] = ~(wx1n | wg0);
	assign wh[2] = ~(wx1n | wh[3]);

	wire wg2n = ~(wk[1] | wk[2]);

	wire [15:0] wsel_n = ~{ {4{wk[3]}} & wh, {4{wk[2]}} & wh,
	                        {4{wk[1]}} & wh, {4{wk[0]}} & wh };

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
		if (~wrstn)
			wk <= 4'b0001;
		else if (wh[3])
			wk <= {wk[2:0], wk[3]};

	always @(posedge wclk or negedge wrstn)
		if (~wrstn)
			wg3 <= 1'b0;
		else if (wsel_n[7])
			wg3 <= wg3;
		else
			wg3 <= ~wg4;

	always @(posedge wclk or negedge wrstn)
		if (~wrstn)
			wg4 <= 1'b0;
		else if (wsel_n[15])
			wg4 <= wg4;
		else
			wg4 <= wg3;

	// ---------------- read pointer: one-cold ring, no decoder ------------
	// rdata has its own enable, so the selects need no gating.
	// Gray bit 0 is carried inverted (rg0n).
	reg [15:0] rsel_n;
	reg rg0n, rb1, rg1, rg2, rg3, rg4;

	wire re1_n = ~(ren & ~(rg0n | rb1));
	wire re2_n = ~(ren & ~(rsel_n[3] & rsel_n[11]));
	wire re3_n = ~(ren & ~(rsel_n[7] & rsel_n[15]));

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rsel_n <= 16'hFFFE;
			rg0n   <= 1'b1;
			rb1    <= 1'b0;
		end
		else if (ren) begin
			rsel_n <= {rsel_n[14:0], rsel_n[15]};
			rg0n   <= rb1;
			rb1    <= ~rg0n;
		end

	always @(posedge rclk or negedge rrstn)
		if (~rrstn)
			rg1 <= 1'b0;
		else if (re1_n)
			rg1 <= rg1;
		else
			rg1 <= ~rg1;

	always @(posedge rclk or negedge rrstn)
		if (~rrstn)
			rg2 <= 1'b0;
		else if (re2_n)
			rg2 <= rg2;
		else
			rg2 <= rsel_n[11];

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rg3 <= 1'b0;
			rg4 <= 1'b0;
		end
		else if (re3_n) begin
			rg3 <= rg3;
			rg4 <= rg4;
		end
		else begin
			rg3 <= ~rg4;
			rg4 <= rg3;
		end

	// wcode has bit 2 inverted, rcode has bit 0 inverted.
	wire [4:0] wcode = {wg4, wg3, wg2n, wg1, wg0};
	wire [4:0] rcode = {rg4, rg3, rg2, rg1, rg0n};

	// The second synchronizer stage is merged with the flag compare:
	// each flag is registered from the values the compare inputs would take.
	reg [4:0] wptr, rptr, wptr_buff, rptr_buff;
	reg full_q, empty_q;
	assign wfull  = full_q;
	assign rempty = empty_q;

	always @(posedge wclk or negedge wrstn)
		if (~wrstn) begin
			wptr      <= 5'b00100;
			rptr_buff <= 5'b00001;
			full_q    <= 1'b0;
		end
		else begin
			wptr      <= wcode;
			rptr_buff <= rptr;
			full_q    <= ((wcode ^ rptr_buff) == 5'b11101);
		end

	always @(posedge rclk or negedge rrstn)
		if (~rrstn) begin
			rptr      <= 5'b00001;
			wptr_buff <= 5'b00100;
			empty_q   <= 1'b1;
		end
		else begin
			rptr      <= rcode;
			wptr_buff <= wptr;
			empty_q   <= ((rcode ^ wptr_buff) == 5'b00101);
		end

	// Storage
	wire [16*WIDTH-1:0] mem;
	for (i = 0; i < 16; i = i + 1) begin : word
		reg [WIDTH-1:0] q;
		always @(posedge wclk)
			if (wsel_n[i])
				q <= q;
			else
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
