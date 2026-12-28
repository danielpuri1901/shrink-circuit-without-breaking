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

reg [WIDTH-1:0] RAM_MEM [0:DEPTH-1];

reg [DEPTH-1:0] rsel;
reg [WIDTH-1:0] rmux;
integer j;
integer k;

always @(posedge wclk) begin
	if(wenc)
		RAM_MEM[waddr] <= wdata;
end

always @(*) begin
	for (k = 0; k < DEPTH; k = k + 1)
		rsel[k] = (raddr == k);
end

always @(*) begin
	rmux = {WIDTH{1'b0}};
	for (j = 0; j < DEPTH; j = j + 1)
		rmux = rmux | ({WIDTH{rsel[j]}} & RAM_MEM[j]);
end

always @(posedge rclk) begin
	if(renc)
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

reg 	[ADDR_WIDTH:0]	waddr_bin;
reg 	[ADDR_WIDTH:0]	raddr_bin;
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

always @(posedge wclk or negedge wrstn) begin
	if(~wrstn) begin
		waddr_bin <= 'd0;
		wptr      <= 'd0;
	end
	else begin
		if(wen)
			waddr_bin <= waddr_bin + 1'd1;
		wptr <= waddr_bin;
	end
end

always @(posedge rclk or negedge rrstn) begin
	if(~rrstn) begin
		raddr_bin <= 'd0;
		rptr      <= 'd0;
	end
	else begin
		if(ren)
			raddr_bin <= raddr_bin + 1'd1;
		rptr <= raddr_bin;
	end
end

always @(posedge wclk or negedge wrstn) begin
	if(~wrstn) begin
		rptr_buff <= 'd0;
		rptr_syn  <= 'd0;
	end
	else begin
		rptr_buff <= rptr;
		rptr_syn  <= rptr_buff;
	end
end

always @(posedge rclk or negedge rrstn) begin
	if(~rrstn) begin
		wptr_buff <= 'd0;
		wptr_syn  <= 'd0;
	end
	else begin
		wptr_buff <= wptr;
		wptr_syn  <= wptr_buff;
	end
end

assign wfull  = (wptr == {~rptr_syn[ADDR_WIDTH], rptr_syn[ADDR_WIDTH-1:0]});
assign rempty = (rptr == wptr_syn);

dual_port_RAM #(.DEPTH(DEPTH),
				.WIDTH(WIDTH)
) dual_port_RAM (
	.wclk (wclk),
	.wenc (wen),
	.waddr(waddr_bin[ADDR_WIDTH-1:0]),
	.wdata(wdata),
	.rclk (rclk),
	.renc (ren),
	.raddr(raddr_bin[ADDR_WIDTH-1:0]),
	.rdata(rdata)
);

endmodule
