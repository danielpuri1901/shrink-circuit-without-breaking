module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Hours,Mins,Secs;

wire sw = Secs[5] & Secs[4] & Secs[3] & Secs[1] & Secs[0];
wire mw = sw & Mins[5] & Mins[4] & Mins[3] & Mins[1] & Mins[0];
wire hw = mw & Hours[4] & Hours[2] & Hours[1] & Hours[0];

always @(posedge CLK or posedge RST) begin
	if (RST)
		Secs <= 0;
	else
		Secs <= (Secs + 1) & {{4{~sw}},2'b11};
end

always @(posedge CLK or posedge RST) begin
	if (RST)
		Mins <= 0;
	else
		Mins <= (Mins + sw) & {{4{~mw}},2'b11};
end

always @(posedge CLK or posedge RST) begin
	if (RST)
		Hours <= 0;
	else
		Hours <= {1'b0, (Hours[4:0] + mw) & {2'b11,{3{~hw}}}};
end

endmodule
