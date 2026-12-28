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

    // Storage: 12 words, 6 bits each.
    // Word 0 is stored true, words 1-11 are stored inverted so that the
    // read tree maps onto alternating NOR/NAND levels without inverters.
    reg [5:0] w0;
    reg [5:0] n1, n2, n3, n4, n5, n6, n7, n8, n9, n10, n11;

    wire [5:0] wdn = ~write_data;

    // ---------------- write decode ----------------
    wire wa_hi = ~(write_addr[7] | write_addr[6]);
    wire wa_lo = ~(write_addr[5] | write_addr[4]);
    wire wv_n  = ~(write_en & wa_hi & wa_lo);

    // Words 0-7 are held by reset while rst_n is low, so only words 8-11
    // need their enable blocked by rst_n.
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

    // Inverted storage: a cleared word is all ones
    always @(posedge clk or negedge rst_n)
        if (!rst_n) n1 <= 6'h3f; else if (e1) n1 <= wdn;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) n2 <= 6'h3f; else if (e2) n2 <= wdn;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) n3 <= 6'h3f; else if (e3) n3 <= wdn;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) n4 <= 6'h3f; else if (e4) n4 <= wdn;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) n5 <= 6'h3f; else if (e5) n5 <= wdn;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) n6 <= 6'h3f; else if (e6) n6 <= wdn;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) n7 <= 6'h3f; else if (e7) n7 <= wdn;

    // Words 8-11 are not cleared by reset, they only hold
    always @(posedge clk) if (e8)  n8  <= wdn;
    always @(posedge clk) if (e9)  n9  <= wdn;
    always @(posedge clk) if (e10) n10 <= wdn;
    always @(posedge clk) if (e11) n11 <= wdn;

    // ---------------- read decode ----------------
    // Reads of addresses above 11 are undefined and used as don't-cares.
    // read_en is merged into the column select, so rows 1 and 2 use the
    // raw address bits.
    wire a0n = ~read_addr[0];
    wire p1n = ~(read_en & read_addr[1]);
    wire p0n = ~(read_en & p1n);
    wire c0  = ~(p0n | read_addr[0]);
    wire c1  = ~(p0n | a0n);
    wire c2  = ~(p1n | read_addr[0]);
    wire c3  = ~(p1n | a0n);
    wire r0  = ~(read_addr[3] | read_addr[2]);

    wire sn0  = ~(r0 & c0);
    wire s0   = ~sn0;
    wire sn1  = ~(r0 & c1);
    wire sn2  = ~(r0 & c2);
    wire sn3  = ~(r0 & c3);
    wire sn4  = ~(read_addr[2] & c0);
    wire sn5  = ~(read_addr[2] & c1);
    wire sn6  = ~(read_addr[2] & c2);
    wire sn7  = ~(read_addr[2] & c3);
    wire sn8  = ~(read_addr[3] & c0);
    wire sn9  = ~(read_addr[3] & c1);
    wire sn10 = ~(read_addr[3] & c2);
    wire sn11 = ~(read_addr[3] & c3);

    // ---------------- read mux ----------------
    wire [5:0] l0  = ~(w0  & {6{s0}});
    wire [5:0] h1  = ~(n1  | {6{sn1}});
    wire [5:0] h2  = ~(n2  | {6{sn2}});
    wire [5:0] h3  = ~(n3  | {6{sn3}});
    wire [5:0] h4  = ~(n4  | {6{sn4}});
    wire [5:0] h5  = ~(n5  | {6{sn5}});
    wire [5:0] h6  = ~(n6  | {6{sn6}});
    wire [5:0] h7  = ~(n7  | {6{sn7}});
    wire [5:0] h8  = ~(n8  | {6{sn8}});
    wire [5:0] h9  = ~(n9  | {6{sn9}});
    wire [5:0] h10 = ~(n10 | {6{sn10}});
    wire [5:0] h11 = ~(n11 | {6{sn11}});

    wire [5:0] p0 = ~(h1 | h2);
    wire [5:0] p1 = ~(h4 | h5);
    wire [5:0] p2 = ~(h6 | h7);
    wire [5:0] p3 = ~(h8 | h9);
    wire [5:0] p4 = ~(h10 | h11);

    wire [5:0] q0 = ~(l0 & p0);
    wire [5:0] q1 = ~(p1 & p2);
    wire [5:0] q2 = ~(p3 & p4);

    wire [5:0] rd_next = ~(~(q0 | q1) & ~(q2 | h3));

    always @(posedge clk or negedge rst_n)
        if (!rst_n) read_data <= 6'd0;
        else        read_data <= rd_next;

endmodule
