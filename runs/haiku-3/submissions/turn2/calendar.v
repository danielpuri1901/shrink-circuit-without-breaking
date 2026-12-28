module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Hours,Mins,Secs;

wire sec_end = (Secs == 6'd59);
wire min_end = sec_end & (Mins == 6'd59);
wire hour_end = (Hours[4:0] == 5'd23);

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
		Mins <= (Mins + 6'd1) & {6{~(Mins == 6'd59)}};
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		Hours <= 0;
	else if (min_end)
		Hours <= {1'b0, (Hours[4:0] + 5'd1) & {5{~hour_end}}};
end

endmodule
