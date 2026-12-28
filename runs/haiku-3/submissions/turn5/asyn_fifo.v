`timescale 1ns/1ns

/***************************************RAM*****************************************/
module dual_port_RAM #(parameter DEPTH = 16,  parameter WIDTH = 8)
(
	 input wclk	,
	 input wenc	,
	 input [$clog2(DEPTH)-1:0] waddr  ,
	 input [WIDTH-1:0] wdata ,
	 input rclk	,
	 input renc	,
	 input [$clog2(DEPTH)-1:0] raddr ,
	 output reg [WIDTH-1:0] rdata
);

wire [DEPTH-1:0] wdec;
wire [DEPTH-1:0] rdec;
wire [DEPTH*WIDTH-1:0] mem_flat;

genvar a;
generate
	for (a = 0; a < DEPTH; a = a + 1) begin : g_word
		reg [WIDTH-1:0] q;
		assign wdec[a] = wenc & (waddr == a);
		assign rdec[a] = (raddr == a);
		always @(posedge wclk) begin
			if (wdec[a])
				q <= wdata;
		end
		assign mem_flat[a*WIDTH +: WIDTH] = q;
	end
endgenerate

integer j;
reg [WIDTH-1:0] rmux;
always @* begin
	rmux = {WIDTH{1'b0}};
	for (j = 0; j < DEPTH; j = j + 1)
		rmux = rmux | (mem_flat[j*WIDTH +: WIDTH] & {WIDTH{rdec[j]}});
end

always @(posedge rclk) begin
	if (renc)
		rdata <= rmux;
end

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

wire [ADDR_WIDTH:0]	waddr_bin;
wire [ADDR_WIDTH:0]	raddr_bin;
reg 	[ADDR_WIDTH:0]	wptr;
reg 	[ADDR_WIDTH:0]	rptr;
reg		[ADDR_WIDTH:0]	wptr_buff;
reg		[ADDR_WIDTH:0]	wptr_syn;
reg		[ADDR_WIDTH:0]	rptr_buff;
reg		[ADDR_WIDTH:0]	rptr_syn;

wire wen;
wire ren;
assign wen = winc & ~wfull;
assign ren = rinc & ~rempty;

/* binary counters built as toggle flops with ripple carry enables */
wire [ADDR_WIDTH:0] wcy;
wire [ADDR_WIDTH:0] rcy;
assign wcy[0] = wen;
assign rcy[0] = ren;

genvar i;
generate
	for (i = 0; i < ADDR_WIDTH; i = i + 1) begin : g_cy
		assign wcy[i+1] = wcy[i] & waddr_bin[i];
		assign rcy[i+1] = rcy[i] & raddr_bin[i];
	end
	for (i = 0; i <= ADDR_WIDTH; i = i + 1) begin : g_bit
		reg wq;
		reg rq;
		always @(posedge wclk or negedge wrstn) begin
			if(~wrstn)
				wq <= 1'b0;
			else if(wcy[i])
				wq <= ~wq;
		end
		always @(posedge rclk or negedge rrstn) begin
			if(~rrstn)
				rq <= 1'b0;
			else if(rcy[i])
				rq <= ~rq;
		end
		assign waddr_bin[i] = wq;
		assign raddr_bin[i] = rq;
	end
endgenerate

always @(posedge wclk or negedge wrstn) begin
	if(~wrstn) begin
		wptr <= 'd0;
		rptr_buff <= 'd0;
		rptr_syn <= 'd0;
	end
	else begin
		wptr <= waddr_bin ^ (waddr_bin >> 1);
		rptr_buff <= rptr;
		rptr_syn <= rptr_buff;
	end
end

always @(posedge rclk or negedge rrstn) begin
	if(~rrstn) begin
		rptr <= 'd0;
		wptr_buff <= 'd0;
		wptr_syn <= 'd0;
	end
	else begin
		rptr <= raddr_bin ^ (raddr_bin >> 1);
		wptr_buff <= wptr;
		wptr_syn <= wptr_buff;
	end
end

assign wfull  = (wptr == (rptr_syn ^ {2'b11, {(ADDR_WIDTH-1){1'b0}}}));
assign rempty = (rptr == wptr_syn);

wire [ADDR_WIDTH-1:0]	waddr;
wire [ADDR_WIDTH-1:0]	raddr;
assign waddr = waddr_bin[ADDR_WIDTH-1:0];
assign raddr = raddr_bin[ADDR_WIDTH-1:0];

dual_port_RAM #(.DEPTH(DEPTH),
				.WIDTH(WIDTH)
)dual_port_RAM(
	.wclk (wclk),
	.wenc (wen),
	.waddr(waddr),
	.wdata(wdata),
	.rclk (rclk),
	.renc (ren),
	.raddr(raddr),
	.rdata(rdata)
);

endmodule
