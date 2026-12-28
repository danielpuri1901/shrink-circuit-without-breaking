module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Mins,Secs;
reg [4:0] H;
assign Hours = {1'b0,H};

// seconds: carry chain and wrap at 59
wire c2 = Secs[1] & Secs[0];
wire c3 = c2 & Secs[2];
wire c4 = c3 & Secs[3];
wire c5 = c4 & Secs[4];
wire sw = Secs[5] & Secs[4] & Secs[3] & c2;

// minutes: enabled by sw, wrap at 59
wire e1 = sw & Mins[0];
wire e2 = e1 & Mins[1];
wire e3 = e2 & Mins[2];
wire e4 = e3 & Mins[3];
wire e5 = e4 & Mins[4];
wire mw = e2 & Mins[3] & Mins[4] & Mins[5];

// hours: enabled by mw, natural 5-bit wrap
wire f1 = mw & H[0];
wire f2 = f1 & H[1];
wire f3 = f2 & H[2];
wire f4 = f3 & H[3];

always @(posedge CLK or posedge RST) begin
	if (RST)
		Secs <= 0;
	else
		Secs <= {(Secs[5]^c5)&~sw, (Secs[4]^c4)&~sw, (Secs[3]^c3)&~sw,
		         (Secs[2]^c2)&~sw, Secs[1]^Secs[0], ~Secs[0]};
end

always @(posedge CLK or posedge RST) begin
	if (RST)
		Mins <= 0;
	else
		Mins <= {(Mins[5]^e5)&~mw, (Mins[4]^e4)&~mw, (Mins[3]^e3)&~mw,
		         (Mins[2]^e2)&~mw, Mins[1]^e1, Mins[0]^sw};
end

always @(posedge CLK or posedge RST) begin
	if (RST)
		H <= 0;
	else
		H <= H ^ {f4, f3, f2, f1, mw};
end

endmodule
