`timescale 1ns/1ps
// NOTE: no smaller version found. This is the accepted 53-cell circuit with its
// logic unchanged. The restructurings considered (other carry look-aheads,
// registered next-state bits, shared minute/hour carry) were only counted by
// hand, not synthesized. Each one either saved no cells or broke the count.
module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;

reg [5:0] S, M;
reg [4:0] H;

assign Secs  = S;
assign Mins  = M;
assign Hours = {1'b0, H};

// Helper registers
reg X;    // look-ahead for the seconds carry
reg C;    // high exactly while S == 59
reg A;    // M[1:0] == 3, one cycle late (settles long before C)
reg G;    // M == 59, settles long before C
reg L;    // H[2] & H[1], one cycle late
reg H0b;  // complement of H[0]

// Seconds: low 2 bits count mod 4, high 4 bits count mod 15
wire sc_n  = ~(S[0] & S[1]);
wire sy    = ~(S[3] & S[4]);
wire se5   = ~(sc_n | sy);
wire sd2   = ~(S[2] | C);
wire se3   = ~(sc_n | sd2);
wire se4_n = ~(se3 & S[3]);

always @(posedge CLK)
	if (sy) X <= 1'b0;
	else if (S[5]) X <= S[0];

always @(posedge CLK or posedge RST)
	if (RST) C <= 1'b0;
	else if (S[1]) C <= X;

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

always @(posedge CLK or posedge RST)
	if (RST) S[4] <= 1'b0;
	else if (se4_n) S[4] <= S[4];
	else S[4] <= sy;

always @(posedge CLK or posedge RST)
	if (RST) S[5] <= 1'b0;
	else if (se5) S[5] <= S[2];

// Minutes: same structure, advanced by C
wire mp_n  = ~(C & M[0]);
wire mc_n  = ~(C & A);
wire my    = ~(M[3] & M[4]);
wire me5   = ~(mc_n | my);
wire md2   = ~(M[2] | G);
wire me3   = ~(mc_n | md2);
wire me4_n = ~(me3 & M[3]);
wire mcy_n = ~(C & G);

always @(posedge CLK)
	if (M[0]) A <= M[1];
	else A <= 1'b0;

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

// Hours: low 3 bits count mod 8, high 2 bits count mod 3
wire hr   = ~(mcy_n | H0b);
wire hq_n = ~(hr & H[1]);
wire hv_n = ~(hr & L);
wire hd3  = ~(H[3] | H[4]);

always @(posedge CLK)
	if (H[1]) L <= H[2];
	else L <= 1'b0;

always @(posedge CLK or posedge RST)
	if (RST) H[0] <= 1'b0;
	else if (mcy_n) H[0] <= H[0];
	else H[0] <= H0b;

always @(posedge CLK or posedge RST)
	if (RST) H0b <= 1'b1;
	else if (mcy_n) H0b <= H0b;
	else H0b <= H[0];

always @(posedge CLK or posedge RST)
	if (RST) H[1] <= 1'b0;
	else if (hr) H[1] <= hq_n;

always @(posedge CLK or posedge RST)
	if (RST) H[2] <= 1'b0;
	else if (hq_n) H[2] <= H[2];
	else H[2] <= hv_n;

always @(posedge CLK or posedge RST)
	if (RST) H[4:3] <= 2'b00;
	else if (hv_n) H[4:3] <= H[4:3];
	else H[4:3] <= {H[3], hd3};

endmodule
