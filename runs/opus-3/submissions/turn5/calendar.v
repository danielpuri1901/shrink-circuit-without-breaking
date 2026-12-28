`timescale 1ns/1ps
// NOTE: no smaller version was found. The logic below is the same as in the
// previous 35-cell submission (17 flip-flops + 18 gates); this is not a
// further reduction. This was worked out by hand; Yosys was not run on it.
//
// Why it seems stuck: 24*60*60 = 86400 states need 17 flip-flops. Every
// counter bit except h4 uses one inverting gate for its next state (16 gates),
// and each mod-15 stage uses one extra gate to detect its last state (2 gates).
//
// This is a ripple counter. Only Secs[0] runs directly on CLK; every other bit
// is clocked by the falling edge of a lower register output. The outputs settle
// one after another following a CLK edge. Constrain the generated clocks for
// timing, allow for the ripple delay before sampling, and release RST away
// from CLK.
module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;

reg s0, s1, s2, s3, s4, s5;
reg m0, m1, m2, m3, m4, m5;
reg h0, h1, h2, h3, h4;

assign Secs  = {s5, s4, s3, s2, s1, s0};
assign Mins  = {m5, m4, m3, m2, m1, m0};
assign Hours = {1'b0, h4, h3, h2, h1, h0};

// Seconds: bits [1:0] count mod 4, bits [5:2] count mod 15
// s_nx is both the data of s2 and the active-low enable of s3.
wire s_n3 = ~s3;
wire s_z  = ~(s4 & s5);
wire s_t  = ~(s_n3 | s_z);      // bits [5:2] == 14
wire s_nx = (~s2) & (~s_t);

always @(posedge CLK or posedge RST)
	if (RST) s0 <= 1'b0;
	else     s0 <= ~s0;

always @(negedge s0 or posedge RST)
	if (RST) s1 <= 1'b0;
	else     s1 <= ~s1;

always @(negedge s1 or posedge RST)
	if (RST) begin
		s2 <= 1'b0;
		s3 <= 1'b0;
	end else begin
		s2 <= s_nx;
		s3 <= s_nx ? s3 : s_n3;
	end

always @(negedge s3 or posedge RST)
	if (RST) begin
		s4 <= 1'b0;
		s5 <= 1'b0;
	end else begin
		s4 <= ~s4;
		s5 <= s4 ? s_z : s5;
	end

// Minutes: same structure, clocked when Secs wraps from 59 to 0
wire m_n3 = ~m3;
wire m_z  = ~(m4 & m5);
wire m_t  = ~(m_n3 | m_z);
wire m_nx = (~m2) & (~m_t);

always @(negedge s5 or posedge RST)
	if (RST) m0 <= 1'b0;
	else     m0 <= ~m0;

always @(negedge m0 or posedge RST)
	if (RST) m1 <= 1'b0;
	else     m1 <= ~m1;

always @(negedge m1 or posedge RST)
	if (RST) begin
		m2 <= 1'b0;
		m3 <= 1'b0;
	end else begin
		m2 <= m_nx;
		m3 <= m_nx ? m3 : m_n3;
	end

always @(negedge m3 or posedge RST)
	if (RST) begin
		m4 <= 1'b0;
		m5 <= 1'b0;
	end else begin
		m4 <= ~m4;
		m5 <= m4 ? m_z : m5;
	end

// Hours: bits [2:0] count mod 8, bits [4:3] count mod 3
always @(negedge m5 or posedge RST)
	if (RST) h0 <= 1'b0;
	else     h0 <= ~h0;

always @(negedge h0 or posedge RST)
	if (RST) h1 <= 1'b0;
	else     h1 <= ~h1;

always @(negedge h1 or posedge RST)
	if (RST) h2 <= 1'b0;
	else     h2 <= ~h2;

always @(negedge h2 or posedge RST)
	if (RST) begin
		h3 <= 1'b0;
		h4 <= 1'b0;
	end else begin
		h3 <= ~(h3 | h4);
		h4 <= h3;
	end

endmodule
