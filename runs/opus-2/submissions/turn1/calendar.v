module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Hours,Mins,Secs;

// Per-bit toggle/load enables. Names ending in _n are active low.

// ---- seconds: 2 free bits, then a mod-15 counter ----
wire s1_n  = ~(Secs[0] & Secs[1]);
wire sc_n  = ~Secs[4];
wire sy    = ~(Secs[3] & Secs[5]);
wire sz    = ~(sy | sc_n);
wire sw    = ~(Secs[2] | sz);
wire sx    = ~(s1_n | sw);
wire s4_n  = ~(sx & Secs[3]);
wire s5    = ~(s4_n | sc_n);
wire stc_n = ~(s5 & Secs[5]);

// ---- minutes: same structure, advanced by stc_n ----
wire m0_n  = ~Mins[0];
wire m1    = ~(stc_n | m0_n);
wire m2_n  = ~(m1 & Mins[1]);
wire mc_n  = ~Mins[4];
wire my    = ~(Mins[3] & Mins[5]);
wire mz    = ~(my | mc_n);
wire mw    = ~(Mins[2] | mz);
wire mx    = ~(m2_n | mw);
wire m4_n  = ~(mx & Mins[3]);
wire m5    = ~(m4_n | mc_n);
wire mtc_n = ~(m5 & Mins[5]);

// ---- hours: 3 free bits, then a mod-3 counter ----
wire h0_n  = ~Hours[0];
wire h1    = ~(mtc_n | h0_n);
wire h2_n  = ~(h1 & Hours[1]);
wire hc_n  = ~Hours[2];
wire h3    = ~(h2_n | hc_n);
wire hd    = ~(Hours[3] | Hours[4]);

always @(posedge CLK or posedge RST)
	if (RST) Secs[0] <= 1'b0;
	else Secs[0] <= ~Secs[0];

always @(posedge CLK or posedge RST)
	if (RST) Secs[1] <= 1'b0;
	else if (Secs[0]) Secs[1] <= s1_n;

always @(posedge CLK or posedge RST)
	if (RST) Secs[2] <= 1'b0;
	else if (s1_n) Secs[2] <= Secs[2];
	else Secs[2] <= sw;

always @(posedge CLK or posedge RST)
	if (RST) Secs[3] <= 1'b0;
	else if (sx) Secs[3] <= s4_n;

always @(posedge CLK or posedge RST)
	if (RST) Secs[4] <= 1'b0;
	else if (s4_n) Secs[4] <= Secs[4];
	else Secs[4] <= sc_n;

always @(posedge CLK or posedge RST)
	if (RST) Secs[5] <= 1'b0;
	else if (s5) Secs[5] <= Secs[2];

always @(posedge CLK or posedge RST)
	if (RST) Mins[0] <= 1'b0;
	else if (stc_n) Mins[0] <= Mins[0];
	else Mins[0] <= m0_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[1] <= 1'b0;
	else if (m1) Mins[1] <= m2_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[2] <= 1'b0;
	else if (m2_n) Mins[2] <= Mins[2];
	else Mins[2] <= mw;

always @(posedge CLK or posedge RST)
	if (RST) Mins[3] <= 1'b0;
	else if (mx) Mins[3] <= m4_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[4] <= 1'b0;
	else if (m4_n) Mins[4] <= Mins[4];
	else Mins[4] <= mc_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[5] <= 1'b0;
	else if (m5) Mins[5] <= Mins[2];

always @(posedge CLK or posedge RST)
	if (RST) Hours[0] <= 1'b0;
	else if (mtc_n) Hours[0] <= Hours[0];
	else Hours[0] <= h0_n;

always @(posedge CLK or posedge RST)
	if (RST) Hours[1] <= 1'b0;
	else if (h1) Hours[1] <= h2_n;

always @(posedge CLK or posedge RST)
	if (RST) Hours[2] <= 1'b0;
	else if (h2_n) Hours[2] <= Hours[2];
	else Hours[2] <= hc_n;

always @(posedge CLK or posedge RST)
	if (RST) Hours[3] <= 1'b0;
	else if (h3) Hours[3] <= hd;

always @(posedge CLK or posedge RST)
	if (RST) Hours[4] <= 1'b0;
	else if (h3) Hours[4] <= Hours[3];

// Hours never exceeds 23, so the top bit is constant zero.
always @(posedge CLK or posedge RST)
	if (RST) Hours[5] <= 1'b0;
	else Hours[5] <= 1'b0;

endmodule
