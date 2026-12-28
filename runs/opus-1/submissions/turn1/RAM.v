module RAM (
	input clk,
	input rst_n,
	
	input write_en,
	input [7:0]write_addr,
	input [5:0]write_data,
	
	input read_en,
	input [7:0]read_addr,
	output reg [5:0]read_data
);

    // Storage: 12 words, 6 bits each (the upper two bits were always zero)
    reg [5:0] w0, w1, w2, w3, w4, w5, w6, w7, w8, w9, w10, w11;

    // ---------------- write decode ----------------
    wire wa_hi = ~(write_addr[7] | write_addr[6]);
    wire wa_lo = ~(write_addr[5] | write_addr[4]);
    wire wv_n  = ~(write_en & ~(~(wa_hi & wa_lo)));

    // Words 0-7 are held in reset while rst_n is low, so only words 8-11
    // need their enable blocked by rst_n; t does this for free.
    wire t     = ~(write_addr[3] & rst_n);
    wire wa    = ~(wv_n | write_addr[2]);
    wire wc    = ~(wv_n | wa);
    wire wr0_n = ~(wa & t);
    wire wr2_n = ~(wa & wr0_n);
    wire wr1_n = ~(wc & t);

    wire wc3_n = ~(write_addr[1] & write_addr[0]);
    wire wc1_n = ~(write_addr[0] & wc3_n);
    wire wc2_n = ~(write_addr[1] & wc3_n);
    wire wc0_n = write_addr[1] | write_addr[0];

    wire e0  = ~(wr0_n | wc0_n);
    wire e1  = ~(wr0_n | wc1_n);
    wire e2  = ~(wr0_n | wc2_n);
    wire e3  = ~(wr0_n | wc3_n);
    wire e4  = ~(wr1_n | wc0_n);
    wire e5  = ~(wr1_n | wc1_n);
    wire e6  = ~(wr1_n | wc2_n);
    wire e7  = ~(wr1_n | wc3_n);
    wire e8  = ~(wr2_n | wc0_n);
    wire e9  = ~(wr2_n | wc1_n);
    wire e10 = ~(wr2_n | wc2_n);
    wire e11 = ~(wr2_n | wc3_n);

    always @(posedge clk or negedge rst_n)
        if (!rst_n) w0 <= 6'd0; else if (e0) w0 <= write_data;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w1 <= 6'd0; else if (e1) w1 <= write_data;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w2 <= 6'd0; else if (e2) w2 <= write_data;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w3 <= 6'd0; else if (e3) w3 <= write_data;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w4 <= 6'd0; else if (e4) w4 <= write_data;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w5 <= 6'd0; else if (e5) w5 <= write_data;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w6 <= 6'd0; else if (e6) w6 <= write_data;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w7 <= 6'd0; else if (e7) w7 <= write_data;

    // Words 8-11 are not cleared by reset, they only hold
    always @(posedge clk) if (e8)  w8  <= write_data;
    always @(posedge clk) if (e9)  w9  <= write_data;
    always @(posedge clk) if (e10) w10 <= write_data;
    always @(posedge clk) if (e11) w11 <= write_data;

    // ---------------- read decode ----------------
    // Reads of addresses above 11 are undefined and used as don't-cares
    wire rz    = ~(read_addr[1] | read_addr[0]);
    wire rc3_n = ~(read_addr[1] & read_addr[0]);
    wire rc1_n = ~(read_addr[0] & rc3_n);
    wire rc2_n = ~(read_addr[1] & rc3_n);
    wire rc0_n = ~(read_en & rz);
    wire rp    = ~rc0_n;

    wire rr0_n = ~(read_en & ~(read_addr[3] | read_addr[2]));
    wire rr1_n = ~(read_en & read_addr[2]);
    wire rr2_n = ~(read_en & read_addr[3]);

    wire s0  = ~(rr0_n | rc0_n);
    wire s1  = ~(rr0_n | rc1_n);
    wire s2  = ~(rr0_n | rc2_n);
    wire s3  = ~(rr0_n | rc3_n);
    wire s5  = ~(rr1_n | rc1_n);
    wire s6  = ~(rr1_n | rc2_n);
    wire s7  = ~(rr1_n | rc3_n);
    wire s9  = ~(rr2_n | rc1_n);
    wire s10 = ~(rr2_n | rc2_n);
    wire s11 = ~(rr2_n | rc3_n);

    // ---------------- read mux ----------------
    wire [5:0] p48 = ~(~(w4 & {6{read_addr[2]}}) & ~(w8 & {6{read_addr[3]}}));
    wire [5:0] l48 = ~(p48 & {6{rp}});

    wire [5:0] h0 = ~(l48 & ~(w0 & {6{s0}}));
    wire [5:0] h1 = ~(~(w1 & {6{s1}}) & ~(w2 & {6{s2}}));
    wire [5:0] h2 = ~(~(w3 & {6{s3}}) & ~(w5 & {6{s5}}));
    wire [5:0] h3 = ~(~(w6 & {6{s6}}) & ~(w7 & {6{s7}}));
    wire [5:0] h4 = ~(~(w9 & {6{s9}}) & ~(w10 & {6{s10}}));
    wire [5:0] l11 = ~(w11 & {6{s11}});

    wire [5:0] g0 = ~(h1 | h2);
    wire [5:0] g1 = ~(h3 | h4);
    wire [5:0] g2 = ~(~(g0 & g1));
    wire [5:0] g3 = ~h0 & l11;
    wire [5:0] rd_next = ~(g2 & g3);

    always @(posedge clk or negedge rst_n)
        if (!rst_n) read_data <= 6'd0;
        else        read_data <= rd_next;

endmodule
