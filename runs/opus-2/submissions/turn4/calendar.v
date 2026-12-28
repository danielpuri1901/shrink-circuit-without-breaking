module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;
reg [5:0] Secs,Mins;
reg [4:0] hr;

// Hours never exceeds 23, so the top bit is constant zero.
assign Hours = {1'b0, hr};

// Helper registers without a reset. They are recomputed from the counters
// and settle before they are first used after a reset.
reg swn;   // low: Secs >= 56 (one cycle late)
reg spn;   // low: Secs[2] set or Secs >= 56
reg mvp;   // high: Mins >= 56
reg mpp;   // high: Mins[2] set or Mins >= 56
reg mv;    // high: Mins[2:0] == 7 or Mins == 59
reg hw;    // high: hr[2:0] == 7

// High exactly while Secs == 59.
reg t;

// ---- seconds ----
wire s0_n = ~Secs[0];
wire s1_n = ~(Secs[0] & Secs[1]);
wire sx   = ~(s1_n | spn);
wire s4_n = ~(sx & Secs[3]);
wire sc_n = ~Secs[4];
wire s5   = ~(s4_n | sc_n);
wire t_d  = ~(Secs[0] | swn);

// ---- minutes ----
wire m1_n = ~(t & Mins[0]);
wire mb_n = ~Mins[1];
wire m2   = ~(m1_n | mb_n);
wire mx_n = ~(t & mv);
wire m3_n = ~Mins[3];
wire m4   = ~(mx_n | m3_n);
wire m5_n = ~(m4 & Mins[4]);

// ---- hours ----
wire h0   = ~(mx_n | Mins[2]);  // 59:59
wire h1_n = ~(h0 & hr[0]);
wire hb_n = ~hr[1];
wire h2   = ~(h1_n | hb_n);
wire h3_n = ~(h0 & hw);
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
	if (Mins[5]) begin
		if (Mins[3]) mvp <= Mins[4];
	end
	else mvp <= 1'b0;

always @(posedge CLK)
	if (Mins[2]) mpp <= 1'b1;
	else mpp <= mvp;

always @(posedge CLK)
	if (Mins[0]) begin
		if (Mins[1]) mv <= mpp;
	end
	else mv <= 1'b0;

always @(posedge CLK)
	if (hr[0]) begin
		if (hr[1]) hw <= hr[2];
	end
	else hw <= 1'b0;

always @(posedge CLK or posedge RST)
	if (RST) t <= 1'b0;
	else if (Secs[1]) t <= t_d;

// ---- seconds bits ----
always @(posedge CLK or posedge RST)
	if (RST) Secs[0] <= 1'b0;
	else Secs[0] <= s0_n;

always @(posedge CLK or posedge RST)
	if (RST) Secs[1] <= 1'b0;
	else if (Secs[0]) Secs[1] <= s1_n;

always @(posedge CLK or posedge RST)
	if (RST) Secs[2] <= 1'b0;
	else if (!s1_n) Secs[2] <= spn;

always @(posedge CLK or posedge RST)
	if (RST) Secs[3] <= 1'b0;
	else if (sx) Secs[3] <= s4_n;

always @(posedge CLK or posedge RST)
	if (RST) Secs[4] <= 1'b0;
	else if (!s4_n) Secs[4] <= sc_n;

always @(posedge CLK or posedge RST)
	if (RST) Secs[5] <= 1'b0;
	else if (s5) Secs[5] <= Secs[2];

// ---- minutes bits ----
always @(posedge CLK or posedge RST)
	if (RST) Mins[0] <= 1'b0;
	else if (t) Mins[0] <= m1_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[1] <= 1'b0;
	else if (!m1_n) Mins[1] <= mb_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[2] <= 1'b0;
	else if (m2) Mins[2] <= mx_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[3] <= 1'b0;
	else if (!mx_n) Mins[3] <= m3_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[4] <= 1'b0;
	else if (m4) Mins[4] <= m5_n;

always @(posedge CLK or posedge RST)
	if (RST) Mins[5] <= 1'b0;
	else if (!m5_n) Mins[5] <= Mins[2];

// ---- hours bits ----
always @(posedge CLK or posedge RST)
	if (RST) hr[0] <= 1'b0;
	else if (h0) hr[0] <= h1_n;

always @(posedge CLK or posedge RST)
	if (RST) hr[1] <= 1'b0;
	else if (!h1_n) hr[1] <= hb_n;

always @(posedge CLK or posedge RST)
	if (RST) hr[2] <= 1'b0;
	else if (h2) hr[2] <= h3_n;

always @(posedge CLK or posedge RST)
	if (RST) hr[3] <= 1'b0;
	else if (!h3_n) hr[3] <= hd;

always @(posedge CLK or posedge RST)
	if (RST) hr[4] <= 1'b0;
	else if (!h3_n) hr[4] <= hr[3];

endmodule
