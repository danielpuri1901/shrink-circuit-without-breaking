`timescale 1ns/1ns

// Pointer for a 16-word FIFO: Gray count plus one-hot (active low) word select.
// Two extra state bits (b1, b3) make each pointer half a 2-bit Johnson counter,
// so the word-select decoder also provides all of the count enables.
module fifo_ptr16 (
	input 			clk	,
	input 			rstn	,
	input 			en	,
	output 	[15:0]	sel_n	,
	output 	[4:0]	gray
);

reg g0, g1, g2, g3, g4, b1, b3;

wire x1n = ~(en & b1);
wire x0n = ~(en & x1n);
wire g0n = ~g0;
wire [3:0] h;
assign h[0] = ~(x0n | g0);
assign h[1] = ~(x0n | g0n);
assign h[2] = ~(x1n | g0n);
assign h[3] = ~(x1n | g0);

wire b3n = ~b3;
wire g2n = ~g2;
wire [3:0] k;
assign k[0] = ~(b3  | g2);
assign k[1] = ~(b3  | g2n);
assign k[2] = ~(b3n | g2n);
assign k[3] = ~(b3n | g2);

assign sel_n = ~{ {4{k[3]}} & h, {4{k[2]}} & h, {4{k[1]}} & h, {4{k[0]}} & h };
assign gray  = {g4, g3, g2, g1, g0};

always @(posedge clk or negedge rstn)
	if (~rstn) begin
		g0 <= 1'b0;
		b1 <= 1'b0;
	end
	else if (en) begin
		g0 <= x1n;
		b1 <= g0;
	end

always @(posedge clk or negedge rstn)
	if (~rstn)
		g1 <= 1'b0;
	else if (h[1])
		g1 <= ~g1;

always @(posedge clk or negedge rstn)
	if (~rstn) begin
		g2 <= 1'b0;
		b3 <= 1'b0;
	end
	else if (h[3]) begin
		g2 <= b3n;
		b3 <= g2;
	end

always @(posedge clk or negedge rstn)
	if (~rstn)
		g3 <= 1'b0;
	else if (sel_n[7])
		g3 <= g3;
	else
		g3 <= ~g4;

always @(posedge clk or negedge rstn)
	if (~rstn)
		g4 <= 1'b0;
	else if (sel_n[15])
		g4 <= g4;
	else
		g4 <= g3;

endmodule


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

	wire [15:0] wsel_n, rsel_n;
	wire [4:0]  wgray, rgray;

	fifo_ptr16 u_wptr (.clk(wclk), .rstn(wrstn), .en(wen), .sel_n(wsel_n), .gray(wgray));
	fifo_ptr16 u_rptr (.clk(rclk), .rstn(rrstn), .en(ren), .sel_n(rsel_n), .gray(rgray));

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
			if (wsel_n[i])
				q <= q;
			else
				q <= wdata;
		assign mem[i*WIDTH +: WIDTH] = q;
	end

	// AND-OR read mux; the last AND is the synchronous clear of rdata.
	// Words whose selects have equal logic depth share a subtree.
	for (b = 0; b < WIDTH; b = b + 1) begin : rbit
		wire [15:0] col;
		for (i = 0; i < 16; i = i + 1) begin : c
			assign col[i] = mem[i*WIDTH + b];
		end
		wire [15:0] l1 = ~(col | rsel_n);
		wire [7:0]  l2 = ~(l1[7:0] | l1[15:8]);
		wire [3:0]  l3 = ~(l2[3:0] & l2[7:4]);
		wire [1:0]  l4;
		assign l4[0] = ~(l3[0] | l3[1]);
		assign l4[1] = ~(l3[2] | l3[3]);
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
