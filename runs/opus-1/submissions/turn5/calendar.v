`timescale 1ns/1ps
module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;

reg [5:0] S, M;
reg [4:0] H;

assign Secs  = S;
assign Mins  = M;
assign Hours = {1'b0, H};

// Helper registers. They are cleared by the clock while S and M are held
// at 0, so RST must span at least one rising CLK edge if asserted at xx:59.
reg XN;   // low only when S[4]=1 and S[1:0]=2
reg EN;   // low only at S == 27, 31, 59
reg C;    // high exactly while S == 59
reg A;    // M[1:0] == 3, valid late in the minute (S >= 33)
reg G;    // M == 59, valid late in the minute (S >= 34)
reg K;    // high exactly while M == 59 and S == 59

// Seconds: low 2 bits count mod 4, high 4 bits count mod 15
wire sc_n  = ~(S[0] & S[1]);
wire sd2   = ~(S[2] | C);
wire se3   = ~(sc_n | sd2);
wire se4_n = ~(se3 & S[3]);

always @(posedge CLK)
	if (!S[0]) XN <= 1'b1;
	else if (S[4]) XN <= S[1];

// S[0] is always 0 when XN is low
always @(posedge CLK)
	if (XN) EN <= 1'b1;
	else if (S[3]) EN <= S[0];

always @(posedge CLK)
	if (XN) C <= 1'b0;
	else if (S[5]) C <= S[3];

always @(posedge CLK or posedge RST)
	if (RST) S[0] <= 1'b0;
	else S[0] <= ~S[0];

always @(posedge CLK or posedge RST)
	if (RST) S[1] <= 1'b0;
	else if (S[0]) S[1] <= sc_n;

always @(posedge CLK or posedge RST)
	if (RST) S[2] <= 1'b0;
	else if (sc_n) S[2] <= S[2];
	else S[2] <= sd2;

always @(posedge CLK or posedge RST)
	if (RST) S[3] <= 1'b0;
	else if (se3) S[3] <= se4_n;

// EN equals ~S[4] whenever this bit is enabled (S == 15, 31, 47, 59)
always @(posedge CLK or posedge RST)
	if (RST) S[4] <= 1'b0;
	else if (se4_n) S[4] <= S[4];
	else S[4] <= EN;

always @(posedge CLK or posedge RST)
	if (RST) S[5] <= 1'b0;
	else if (EN) S[5] <= S[5];
	else S[5] <= S[2];

// Minutes: same counting scheme, advanced by C
wire mp_n  = ~(C & M[0]);
wire mc_n  = ~(C & A);
wire my    = ~(M[3] & M[4]);
wire me5   = ~(mc_n | my);
wire md2   = ~(M[2] | G);
wire me3   = ~(mc_n | md2);
wire me4_n = ~(me3 & M[3]);

always @(posedge CLK)
	if (!S[5]) A <= 1'b0;
	else if (M[0]) A <= M[1];

always @(posedge CLK)
	if (my) G <= 1'b0;
	else if (M[5]) G <= A;

always @(posedge CLK or posedge RST)
	if (RST) M[0] <= 1'b0;
	else if (C) M[0] <= mp_n;

always @(posedge CLK or posedge RST)
	if (RST) M[1] <= 1'b0;
	else if (mp_n) M[1] <= M[1];
	else M[1] <= mc_n;

always @(posedge CLK or posedge RST)
	if (RST) M[2] <= 1'b0;
	else if (mc_n) M[2] <= M[2];
	else M[2] <= md2;

always @(posedge CLK or posedge RST)
	if (RST) M[3] <= 1'b0;
	else if (me3) M[3] <= me4_n;

always @(posedge CLK or posedge RST)
	if (RST) M[4] <= 1'b0;
	else if (me4_n) M[4] <= M[4];
	else M[4] <= my;

always @(posedge CLK or posedge RST)
	if (RST) M[5] <= 1'b0;
	else if (me5) M[5] <= M[2];

// Hours: advanced by the registered pulse K
// low 3 bits count mod 8, high 2 bits count mod 3
wire hr_n = ~(K & H[0]);
wire h1_n = ~H[1];
wire hq   = ~(hr_n | h1_n);
wire hv_n = ~(hq & H[2]);
wire hd3  = ~(H[3] | H[4]);

always @(posedge CLK)
	if (XN) K <= 1'b0;
	else if (S[3]) K <= G;

always @(posedge CLK or posedge RST)
	if (RST) H[0] <= 1'b0;
	else if (K) H[0] <= hr_n;

always @(posedge CLK or posedge RST)
	if (RST) H[1] <= 1'b0;
	else if (hr_n) H[1] <= H[1];
	else H[1] <= h1_n;

always @(posedge CLK or posedge RST)
	if (RST) H[2] <= 1'b0;
	else if (hq) H[2] <= hv_n;

always @(posedge CLK or posedge RST)
	if (RST) H[4:3] <= 2'b00;
	else if (hv_n) H[4:3] <= H[4:3];
	else H[4:3] <= {H[3], hd3};

endmodule
