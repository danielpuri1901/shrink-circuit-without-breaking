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

// Predecoded write enables (DEPTH = 16: 2 low bits x 2 high bits)
wire [3:0] wlo;
wire [3:0] whi;
assign wlo[0] = wenc & ~waddr[1] & ~waddr[0];
assign wlo[1] = wenc & ~waddr[1] &  waddr[0];
assign wlo[2] = wenc &  waddr[1] & ~waddr[0];
assign wlo[3] = wenc &  waddr[1] &  waddr[0];
assign whi[0] = ~waddr[3] & ~waddr[2];
assign whi[1] = ~waddr[3] &  waddr[2];
assign whi[2] =  waddr[3] & ~waddr[2];
assign whi[3] =  waddr[3] &  waddr[2];

genvar g;
generate
	for (g = 0; g < DEPTH; g = g + 1) begin : WR
		always @(posedge wclk) begin
			if (wlo[g % 4] & whi[g / 4])
				RAM_MEM[g] <= wdata;
		end
	end
endgenerate

// Predecoded read selects
wire [3:0] rlo;
wire [3:0] rhi;
assign rlo[0] = ~raddr[1] & ~raddr[0];
assign rlo[1] = ~raddr[1] &  raddr[0];
assign rlo[2] =  raddr[1] & ~raddr[0];
assign rlo[3] =  raddr[1] &  raddr[0];
assign rhi[0] = ~raddr[3] & ~raddr[2];
assign rhi[1] = ~raddr[3] &  raddr[2];
assign rhi[2] =  raddr[3] & ~raddr[2];
assign rhi[3] =  raddr[3] &  raddr[2];

wire [WIDTH-1:0] rd_acc [0:DEPTH];
assign rd_acc[0] = {WIDTH{1'b0}};
generate
	for (g = 0; g < DEPTH; g = g + 1) begin : RD
		assign rd_acc[g+1] = rd_acc[g] | ({WIDTH{rlo[g % 4] & rhi[g / 4]}} & RAM_MEM[g]);
	end
endgenerate

always @(posedge rclk) begin
	if(renc)
		rdata <= rd_acc[DEPTH];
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
	input 					rinc	,
	input 		[WIDTH-1:0]	wdata	,

	output wire				wfull	,
	output wire				rempty	,
	output wire [WIDTH-1:0]	rdata
);

parameter ADDR_WIDTH = $clog2(DEPTH);

reg [ADDR_WIDTH:0] waddr_bin;
reg [ADDR_WIDTH:0] raddr_bin;
reg [ADDR_WIDTH:0] wptr;
reg [ADDR_WIDTH:0] rptr;
reg [ADDR_WIDTH:0] wptr_buff;
reg [ADDR_WIDTH:0] wptr_syn;
reg [ADDR_WIDTH:0] rptr_buff;
reg [ADDR_WIDTH:0] rptr_syn;

wire wen = winc & ~wfull;
wire ren = rinc & ~rempty;

// write clock domain
always @(posedge wclk or negedge wrstn) begin
	if(!wrstn) begin
		waddr_bin <= 'd0;
		wptr      <= 'd0;
		rptr_buff <= 'd0;
		rptr_syn  <= 'd0;
	end
	else begin
		waddr_bin <= waddr_bin + wen;
		wptr      <= waddr_bin ^ (waddr_bin >> 1);
		rptr_buff <= rptr;
		rptr_syn  <= rptr_buff;
	end
end

// read clock domain
always @(posedge rclk or negedge rrstn) begin
	if(!rrstn) begin
		raddr_bin <= 'd0;
		rptr      <= 'd0;
		wptr_buff <= 'd0;
		wptr_syn  <= 'd0;
	end
	else begin
		raddr_bin <= raddr_bin + ren;
		rptr      <= raddr_bin ^ (raddr_bin >> 1);
		wptr_buff <= wptr;
		wptr_syn  <= wptr_buff;
	end
end

assign wfull  = (wptr == {~rptr_syn[ADDR_WIDTH:ADDR_WIDTH-1], rptr_syn[ADDR_WIDTH-2:0]});
assign rempty = (rptr == wptr_syn);

/***********RAM*********/
dual_port_RAM #(.DEPTH(DEPTH),
				.WIDTH(WIDTH)
) dual_port_RAM(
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
