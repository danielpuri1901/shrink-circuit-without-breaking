module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Mins,Secs;
reg [4:0] H;

assign Hours = {1'b0, H};

wire sec_end  = Secs[5] & Secs[4] & Secs[3] & Secs[1] & Secs[0];
wire min_hit  = Mins[5] & Mins[4] & Mins[3] & Mins[1] & Mins[0];
wire min_end  = sec_end & min_hit;
wire hour_hit = H[4] & H[2] & H[1] & H[0];
wire hour_end = min_end & hour_hit;

wire [5:0] scs = {&Secs[4:0], &Secs[3:0], &Secs[2:0], &Secs[1:0], Secs[0], 1'b1};
wire [5:0] mcs = {&Mins[4:0], &Mins[3:0], &Mins[2:0], &Mins[1:0], Mins[0], 1'b1};
wire [4:0] hcs = {&H[3:0], &H[2:0], &H[1:0], H[0], 1'b1};

always@(posedge CLK or posedge RST) begin
	if (RST)
		Secs <= 0;
	else
		Secs <= (Secs ^ scs) & {{4{~sec_end}}, 2'b11};
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		Mins <= 0;
	else
		Mins <= (Mins ^ (mcs & {6{sec_end}})) & {{4{~min_end}}, 2'b11};
end

always@(posedge CLK or posedge RST) begin
	if (RST)
		H <= 0;
	else
		H <= (H ^ (hcs & {5{min_end}})) & {{2{~hour_end}}, 3'b111};
end

endmodule
