`timescale 1ns/1ps
module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Mins,Secs;
reg [4:0] H;

// Reachable counts are 0..59 (sec/min) and 0..23 (hour), so the
// don't-care codes 60..63 and 24..31 are exploited in the decodes.
wire sw  = Secs[5] & Secs[4] & Secs[3] & Secs[1] & Secs[0];
wire mw  = Mins[5] & Mins[4] & Mins[3] & Mins[1] & Mins[0];
wire en  = sw & mw;
wire h23 = H[4] & H[2] & H[1] & H[0];
wire hc  = en & h23;

assign Hours = {1'b0,H};

always@(posedge CLK or posedge RST) begin
	if (RST)
		Secs <= 0;
	else if (sw)
		Secs <= 0;
	else
		Secs <= Secs + 6'd1;
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		Mins <= 0;
	else if (en)
		Mins <= 0;
	else if (sw)
		Mins <= Mins + 6'd1;
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		H <= 0;
	else if (hc)
		H <= 0;
	else if (en)
		H <= H + 5'd1;
end

endmodule
