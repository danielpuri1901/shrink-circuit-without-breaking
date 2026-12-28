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

// wbin_d / rbin_d hold the binary count delayed by one cycle;
// the "next" value is the true current binary count.
reg  [ADDR_WIDTH:0] wbin_d;
reg  [ADDR_WIDTH:0] rbin_d;
reg                 wen_d;
reg                 ren_d;

wire wen;
wire ren;
assign wen = winc & ~wfull;
assign ren = rinc & ~rempty;

wire [ADDR_WIDTH:0] wcy;
wire [ADDR_WIDTH:0] rcy;
wire [ADDR_WIDTH:0] wnxt;
wire [ADDR_WIDTH:0] rnxt;

assign wcy[0] = wen_d;
assign rcy[0] = ren_d;

genvar i;
generate
	for (i = 0; i < ADDR_WIDTH; i = i + 1) begin : g_cy
		assign wcy[i+1] = wcy[i] & wbin_d[i];
		assign rcy[i+1] = rcy[i] & rbin_d[i];
	end
	for (i = 0; i <= ADDR_WIDTH; i = i + 1) begin : g_nx
		assign wnxt[i] = wbin_d[i] ^ wcy[i];
		assign rnxt[i] = rbin_d[i] ^ rcy[i];
	end
endgenerate

always @(posedge wclk or negedge wrstn) begin
	if(~wrstn) begin
		wbin_d <= 'd0;
		wen_d  <= 1'b0;
	end
	else begin
		wbin_d <= wnxt;
		wen_d  <= wen;
	end
end

always @(posedge rclk or negedge rrstn) begin
	if(~rrstn) begin
		rbin_d <= 'd0;
		ren_d  <= 1'b0;
	end
	else begin
		rbin_d <= rnxt;
		ren_d  <= ren;
	end
end

wire [ADDR_WIDTH:0] wptr;
wire [ADDR_WIDTH:0] rptr;
assign wptr = wbin_d ^ (wbin_d >> 1);
assign rptr = rbin_d ^ (rbin_d >> 1);

reg [ADDR_WIDTH:0] wptr_buff;
reg [ADDR_WIDTH:0] wptr_syn;
reg [ADDR_WIDTH:0] rptr_buff;
reg [ADDR_WIDTH:0] rptr_syn;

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

assign wfull  = (wptr == (rptr_syn ^ {2'b11, {(ADDR_WIDTH-1){1'b0}}}));
assign rempty = (rptr == wptr_syn);

wire [ADDR_WIDTH-1:0] waddr;
wire [ADDR_WIDTH-1:0] raddr;
assign waddr = wnxt[ADDR_WIDTH-1:0];
assign raddr = rnxt[ADDR_WIDTH-1:0];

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
