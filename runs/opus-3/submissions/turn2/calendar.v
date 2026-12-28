`timescale 1ns/1ps
module calendar(CLK,RST,Hours,Mins,Secs);
input CLK,RST;
output [5:0] Hours,Mins,Secs;

reg [5:0] S, M;
reg [4:0] H;

assign Secs  = S;
assign Mins  = M;
assign Hours = {1'b0, H};

// Gates are written in De Morgan form so that each clock enable
// uses the same polarity as the shared NAND/NOR node driving it.

// Seconds: bits [1:0] count mod 4, bits [5:2] count mod 15
wire s_n4  = ~S[0] | ~S[1];
wire s_a   = ~S[3] | ~S[4];
wire s_p   = ~s_n4 & ~s_a;
wire ncm   = ~s_p | ~S[5];        // low when Secs == 59
wire cm    = ~ncm;
wire s_nx  = ~S[2] & ~cm;
wire s_e3  = ~s_n4 & ~s_nx;
wire s_ne4 = ~s_e3 | ~S[3];

// Minutes: same structure, enabled by the seconds carry
wire m_n0  = ~M[0];
wire m_e1  = ~ncm & ~m_n0;
wire m_n4  = ~m_e1 | ~M[1];
wire m_a   = ~M[3] | ~M[4];
wire m_p   = ~m_n4 & ~m_a;
wire nch   = ~m_p | ~M[5];        // low when Mins == 59 and Secs == 59
wire ch    = ~nch;
wire m_nx  = ~M[2] & ~ch;
wire m_e3  = ~m_n4 & ~m_nx;
wire m_ne4 = ~m_e3 | ~M[3];

// Hours: bits [2:0] count mod 8, bits [4:3] count mod 3
wire h_ne1 = ~ch | ~H[0];
wire h_n1  = ~H[1];
wire h_e2  = ~h_ne1 & ~h_n1;
wire h_ne3 = ~h_e2 | ~H[2];

always @(posedge CLK or posedge RST) begin
	if (RST) begin
		S <= 6'd0;
		M <= 6'd0;
		H <= 5'd0;
	end else begin
		S[0] <= ~S[0];
		S[1] <= S[0]  ? s_n4 : S[1];
		S[2] <= s_n4  ? S[2] : s_nx;
		S[3] <= s_e3  ? s_ne4 : S[3];
		S[4] <= s_ne4 ? S[4] : s_a;
		S[5] <= s_p   ? S[2] : S[5];

		M[0] <= ncm   ? M[0] : m_n0;
		M[1] <= m_e1  ? m_n4 : M[1];
		M[2] <= m_n4  ? M[2] : m_nx;
		M[3] <= m_e3  ? m_ne4 : M[3];
		M[4] <= m_ne4 ? M[4] : m_a;
		M[5] <= m_p   ? M[2] : M[5];

		H[0] <= nch   ? H[0] : h_ne1;
		H[1] <= h_ne1 ? H[1] : h_n1;
		H[2] <= h_e2  ? h_ne3 : H[2];
		H[3] <= h_ne3 ? H[3] : (~H[3] & ~H[4]);
		H[4] <= h_ne3 ? H[4] : H[3];
	end
end

endmodule
