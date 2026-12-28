`timescale 1ns/1ps
module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;

reg [5:0] S, M;
reg [4:0] H;

assign Secs  = S;
assign Mins  = M;
assign Hours = {1'b0, H};

// Seconds: low 2 bits count mod 4, high 4 bits count mod 15
wire sc_n  = ~(S[0] & S[1]);
wire sy    = ~(S[3] & S[4]);
wire se5   = ~(sc_n | sy);
wire scy_n = ~(se5 & S[5]);
wire scy   = ~scy_n;
wire sd2   = ~(S[2] | scy);
wire se3   = ~(sc_n | sd2);
wire se4_n = ~(se3 & S[3]);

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

// Minutes: same structure, advanced by the seconds carry
wire mp_n  = ~(scy & M[0]);
wire mp    = ~mp_n;
wire mc_n  = ~(mp & M[1]);
wire my    = ~(M[3] & M[4]);
wire me5   = ~(mc_n | my);
wire mcy_n = ~(me5 & M[5]);
wire mcy   = ~mcy_n;
wire md2   = ~(M[2] | mcy);
wire me3   = ~(mc_n | md2);
wire me4_n = ~(me3 & M[3]);

always @(posedge CLK or posedge RST)
	if (RST) M[0] <= 1'b0;
	else if (scy) M[0] <= mp_n;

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
wire hr_n = ~(mcy & H[0]);
wire hg   = ~(H[0] & H[1]);
wire hu   = ~(mcy_n | hg);
wire hv_n = ~(hu & H[2]);
wire hd3  = ~(H[3] | H[4]);

always @(posedge CLK or posedge RST)
	if (RST) H[0] <= 1'b0;
	else if (mcy) H[0] <= hr_n;

always @(posedge CLK or posedge RST)
	if (RST) H[1] <= 1'b0;
	else if (hr_n) H[1] <= H[1];
	else H[1] <= hg;

always @(posedge CLK or posedge RST)
	if (RST) H[2] <= 1'b0;
	else if (hu) H[2] <= hv_n;

always @(posedge CLK or posedge RST)
	if (RST) H[4:3] <= 2'b00;
	else if (hv_n) H[4:3] <= H[4:3];
	else H[4:3] <= {H[3], hd3};

endmodule
