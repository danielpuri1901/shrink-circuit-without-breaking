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

always @(posedge wclk) begin
	if(wenc)
		RAM_MEM[waddr] <= wdata;
end

always @(posedge rclk) begin
	if(renc)
		rdata <= RAM_MEM[raddr];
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

reg [ADDR_WIDTH:0] wbin;
reg [ADDR_WIDTH:0] rbin;
reg [ADDR_WIDTH:0] wptr;
reg [ADDR_WIDTH:0] rptr;
reg [ADDR_WIDTH:0] wptr_buff;
reg [ADDR_WIDTH:0] wptr_syn;
reg [ADDR_WIDTH:0] rptr_buff;
reg [ADDR_WIDTH:0] rptr_syn;

wire wen;
wire ren;
assign wen = winc & ~wfull;
assign ren = rinc & ~rempty;

// binary counters (increment on enable)
always @(posedge wclk or negedge wrstn) begin
	if(~wrstn)
		wbin <= 'd0;
	else if(wen)
		wbin <= wbin + 1'b1;
end

always @(posedge rclk or negedge rrstn) begin
	if(~rrstn)
		rbin <= 'd0;
	else if(ren)
		rbin <= rbin + 1'b1;
end

always @(posedge wclk or negedge wrstn) begin
	if(~wrstn) begin
		wptr     <= 'd0;
		rptr_buff <= 'd0;
		rptr_syn <= 'd0;
	end
	else begin
		wptr     <= wbin ^ (wbin >> 1);
		rptr_buff <= rptr;
		rptr_syn <= rptr_buff;
	end
end

always @(posedge rclk or negedge rrstn) begin
	if(~rrstn) begin
		rptr     <= 'd0;
		wptr_buff <= 'd0;
		wptr_syn <= 'd0;
	end
	else begin
		rptr     <= rbin ^ (rbin >> 1);
		wptr_buff <= wptr;
		wptr_syn <= wptr_buff;
	end
end

assign wfull  = (wptr == (rptr_syn ^ {2'b11, {(ADDR_WIDTH-1){1'b0}}}));
assign rempty = (rptr == wptr_syn);

wire [ADDR_WIDTH-1:0] waddr;
wire [ADDR_WIDTH-1:0] raddr;
assign waddr = wbin[ADDR_WIDTH-1:0];
assign raddr = rbin[ADDR_WIDTH-1:0];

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
