`timescale 1ns/1ps
module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Mins,Secs;
reg [4:0] H;

wire sw  = Secs[5] & Secs[4] & Secs[3] & Secs[1] & Secs[0];
wire mw  = Mins[5] & Mins[4] & Mins[3] & Mins[1] & Mins[0];
wire en  = sw & mw;
wire et  = en & H[2] & H[1] & H[0];

assign Hours = {1'b0,H};

// Per-bit toggle masks (bit i flips when TS[i] is 1).
// Seconds: wrap 59 -> 0 by toggling the high bits at sw and inhibiting bit 2.
wire [5:0] TS = {
	sw | (&Secs[4:0]),
	sw | (&Secs[3:0]),
	sw | (&Secs[2:0]),
	~sw & Secs[1] & Secs[0],
	Secs[0],
	1'b1
};

// Minutes: toggle only on sw; wrap 59 -> 0 by toggling high bits at mw.
wire [5:0] TM = {
	sw & ((&Mins[4:0]) | mw),
	sw & ((&Mins[3:0]) | mw),
	sw & ((&Mins[2:0]) | mw),
	sw & ~mw & Mins[1] & Mins[0],
	sw & Mins[0],
	sw
};

// Hours: toggle only on en; wrap 23 -> 0 (23 = 10111, 24 = 11000 unreachable).
wire [4:0] TH = {
	et & (H[3] ^ H[4]),
	et & ~H[4],
	en & H[1] & H[0],
	en & H[0],
	en
};

always@(posedge CLK or posedge RST) begin
	if (RST)
		Secs <= 6'd0;
	else
		Secs <= Secs ^ TS;
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		Mins <= 6'd0;
	else
		Mins <= Mins ^ TM;
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		H <= 5'd0;
	else
		H <= H ^ TH;
end

endmodule
