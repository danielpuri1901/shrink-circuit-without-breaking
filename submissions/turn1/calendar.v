module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Mins,Secs;
reg [4:0] H;

wire [5:0] sn = Secs + 6'd1;
wire sw = (sn == 6'd60);
wire mw = (Mins == 6'd59);
wire [4:0] hn = H + 5'd1;

assign Hours = {1'b0,H};

always@(posedge CLK or posedge RST) begin
	if (RST)
		Secs <= 0;
	else
		Secs <= sw ? 6'd0 : sn;
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		Mins <= 0;
	else if (sw)
		Mins <= mw ? 6'd0 : Mins + 6'd1;
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		H <= 0;
	else if (sw & mw)
		H <= {hn[4]&~hn[3], hn[3]&~hn[4], hn[2:0]};
end

endmodule
