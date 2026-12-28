module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Hours,Mins,Secs;

wire sec_end  = Secs[5] & Secs[4] & Secs[3] & Secs[1] & Secs[0];
wire min_hit  = Mins[5] & Mins[4] & Mins[3] & Mins[1] & Mins[0];
wire min_end  = sec_end & min_hit;
wire hour_hit = Hours[4] & Hours[2] & Hours[1] & Hours[0];

always@(posedge CLK or posedge RST) begin
	if (RST)
		Secs <= 0;
	else
		Secs <= (Secs + 6'd1) & {6{~sec_end}};
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		Mins <= 0;
	else if (sec_end)
		Mins <= (Mins + 6'd1) & {6{~min_hit}};
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		Hours <= 0;
	else if (min_end)
		Hours <= {1'b0, (Hours[4:0] + 5'd1) & {5{~hour_hit}}};
end

endmodule
