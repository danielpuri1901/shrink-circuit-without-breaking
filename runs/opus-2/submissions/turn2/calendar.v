module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Secs,Mins;
reg [4:0] hr;

// Hours never exceeds 23, so the top bit is constant zero.
assign Hours = {1'b0, hr};

// Helper registers, active low. Those without a reset are recomputed from
// the counters and settle before they are first used after a reset.
reg swn;   // low: Secs >= 56
reg spn;   // low: Secs[2] set or Secs >= 56
reg syn;   // low during second 58
reg tn;    // low during second 59
reg mvn;   // low: Mins >= 56
reg mpn;   // low: Mins[2] set or Mins >= 56
reg mqn;   // low: carry into Mins[3] is armed
reg mxn;   // low: Mins == 59

// ---- seconds ----
wire s0_n = ~Secs[0];
wire s1_n = ~(Secs[0] & Secs[1]);
wire sx   = ~(s1_n | spn);
wire s4_n = ~(sx & Secs[3]);
wire sc_n = ~Secs[4];
wire s5   = ~(s4_n | sc_n);

// ---- minutes ----
wire m0_n = ~Mins[0];
wire m1   = ~(tn | m0_n);
wire m2_n = ~(m1 & Mins[1]);
wire mx   = ~(tn | mqn);
wire m4_n = ~(mx & Mins[3]);
wire mc_n = ~Mins[4];
wire m5   = ~(m4_n | mc_n);

// ---- hours ----
wire h0   = ~(tn | mxn);
wire h1_n = ~(h0 & hr[0]);
wire hb_n = ~hr[1];
wire h2   = ~(h1_n | hb_n);
wire h3_n = ~(h2 & hr[2]);
wire hd   = ~(hr[3] | hr[4]);

// ---- helper registers ----
always @(posedge CLK)
	if (Secs[5]) begin
		if (Secs[3]) swn <= sc_n;
	end
	else swn <= 1'b1;

always @(posedge CLK)
	if (Secs[2]) spn <= 1'b0;
	else spn <= swn;

always @(posedge CLK)
	if (Secs[1]) syn <= 1'b1;
	else syn <= swn;

always @(posedge CLK or posedge RST)
	if (RST) tn <= 1'b1;
	else if (Secs[1]) tn <= syn;

always @(posedge CLK)
	if (Mins[5]) begin
		if (Mins[3]) mvn <= mc_n;
	end
	else mvn <= 1'b1;

always @(posedge CLK)
	if (Mins[2]) mpn <= 1'b0;
	else mpn <= mvn;

always @(posedge CLK)
	if (Mins[0]) begin
		if (Mins[1]) mqn <= mpn;
	end
	else mqn <= 1'b1;

always @(posedge CLK)
	if (Mins[0]) begin
		if (Mins[1]) mxn <= mvn;
	end
	else mxn <= 1'b1;

// ---- seconds bits ----
always @(posedge CLK or posedge RST)
	if (RST) Secs[0] <= 1'b0;
	else Secs[0] <= s0_n;

always @(posedge CLK or posedge RST)
	if (RST) Secs[1] <= 1'b0;
	else if (Secs[0]) Secs[1] <= s1_n;

always @(posedge CLK or posedge RST)
	if (RST) Secs[2] <= 1'b0;
	else if (s1_n) Secs[2] <= Secs[2];
	else Secs[2] <= spn;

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

// ---- minutes bits ----
always @(posedge CLK or posedge RST)
	if (RST) Mins[0] <= 1'b0;
	else if (tn) Mins[0] <= Mins[0];
	else Mins[0] <= m0_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[1] <= 1'b0;
	else if (m1) Mins[1] <= m2_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[2] <= 1'b0;
	else if (m2_n) Mins[2] <= Mins[2];
	else Mins[2] <= mpn;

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

// ---- hours bits ----
always @(posedge CLK or posedge RST)
	if (RST) hr[0] <= 1'b0;
	else if (h0) hr[0] <= h1_n;

always @(posedge CLK or posedge RST)
	if (RST) hr[1] <= 1'b0;
	else if (h1_n) hr[1] <= hr[1];
	else hr[1] <= hb_n;

always @(posedge CLK or posedge RST)
	if (RST) hr[2] <= 1'b0;
	else if (h2) hr[2] <= h3_n;

always @(posedge CLK or posedge RST)
	if (RST) hr[3] <= 1'b0;
	else if (h3_n) hr[3] <= hr[3];
	else hr[3] <= hd;

always @(posedge CLK or posedge RST)
	if (RST) hr[4] <= 1'b0;
	else if (h3_n) hr[4] <= hr[4];
	else hr[4] <= hr[3];

endmodule
