// Ripple-clocked calendar: each counter stage is clocked by the falling edge
// of the stage before it, so all outputs still change in the same CLK cycle
// (after clock-to-Q ripple delay). Note for timing constraints: the derived
// clocks are Secs/Mins/Hours bits, not only CLK.
module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;

reg s0,s1,s2,s3,s4,s5;
reg m0,m1,m2,m3,m4,m5;
reg h0,h1,h2,h3,h4;

assign Secs  = {s5,s4,s3,s2,s1,s0};
assign Mins  = {m5,m4,m3,m2,m1,m0};
assign Hours = {1'b0,h4,h3,h2,h1,h0};

// Helper registers without a reset. They are always refreshed
// before they are used after a reset.
reg swn;   // low: Secs >= 56
reg sx;    // low: Secs[2] set or Secs >= 56
reg mwn;   // low: Mins >= 56
reg mx;    // low: Mins[2] set or Mins >= 56

wire s3_n = ~s3;
wire m3_n = ~m3;

// ---- seconds ----
always @(posedge CLK or posedge RST)
	if (RST) s0 <= 1'b0;
	else s0 <= ~s0;

always @(negedge s0 or posedge RST)
	if (RST) s1 <= 1'b0;
	else s1 <= ~s1;

always @(posedge s0)
	if (!s4) swn <= 1'b1;
	else if (s5) swn <= s3_n;

always @(posedge s1)
	if (s2) sx <= 1'b0;
	else sx <= swn;

always @(negedge s1 or posedge RST)
	if (RST) s2 <= 1'b0;
	else s2 <= sx;

always @(negedge s1 or posedge RST)
	if (RST) s3 <= 1'b0;
	else if (!sx) s3 <= s3_n;

always @(negedge s3 or posedge RST)
	if (RST) s4 <= 1'b0;
	else s4 <= ~s4;

always @(negedge s4 or posedge RST)
	if (RST) s5 <= 1'b0;
	else s5 <= swn;

// ---- minutes (Secs[5] falls only at 59 -> 0) ----
always @(negedge s5 or posedge RST)
	if (RST) m0 <= 1'b0;
	else m0 <= ~m0;

always @(negedge m0 or posedge RST)
	if (RST) m1 <= 1'b0;
	else m1 <= ~m1;

always @(posedge m0)
	if (!m4) mwn <= 1'b1;
	else if (m5) mwn <= m3_n;

always @(posedge m1)
	if (m2) mx <= 1'b0;
	else mx <= mwn;

always @(negedge m1 or posedge RST)
	if (RST) m2 <= 1'b0;
	else m2 <= mx;

always @(negedge m1 or posedge RST)
	if (RST) m3 <= 1'b0;
	else if (!mx) m3 <= m3_n;

always @(negedge m3 or posedge RST)
	if (RST) m4 <= 1'b0;
	else m4 <= ~m4;

always @(negedge m4 or posedge RST)
	if (RST) m5 <= 1'b0;
	else m5 <= mwn;

// ---- hours (Mins[5] falls only at 59 -> 0) ----
always @(negedge m5 or posedge RST)
	if (RST) h0 <= 1'b0;
	else h0 <= ~h0;

always @(negedge h0 or posedge RST)
	if (RST) h1 <= 1'b0;
	else h1 <= ~h1;

always @(negedge h1 or posedge RST)
	if (RST) h2 <= 1'b0;
	else h2 <= ~h2;

// Hours[4:3] counts 0,1,2
always @(negedge h2 or posedge RST)
	if (RST) h3 <= 1'b0;
	else h3 <= ~(h3 | h4);

always @(negedge h2 or posedge RST)
	if (RST) h4 <= 1'b0;
	else h4 <= h3;

endmodule
