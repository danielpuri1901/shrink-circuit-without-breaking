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

    // Storage: 12 words, 6 bits each (the upper two bits were never visible).
    // Words 0-3 are stored true, words 4-11 are stored inverted so that the
    // read tree maps onto alternating NOR/NAND levels without inverters.
    reg [5:0] w0, w1, w2, w3;
    reg [5:0] n4, n5, n6, n7, n8, n9, n10, n11;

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
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w1 <= 6'd0; else if (e1) w1 <= write_data;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w2 <= 6'd0; else if (e2) w2 <= write_data;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) w3 <= 6'd0; else if (e3) w3 <= write_data;

    // Inverted storage: a cleared word is all ones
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
    // Split as {read_en, addr[1]} x {row, addr[0]} so that read_en is
    // absorbed once instead of once per row.
    wire en_n = ~read_en;
    wire a0n  = ~read_addr[0];
    wire a2n  = ~read_addr[2];
    wire a3n  = ~read_addr[3];

    wire x0   = ~(en_n | read_addr[1]);
    wire x0n  = ~x0;
    wire x1n  = ~(read_en & read_addr[1]);
    wire x1   = ~x1n;

    wire z    = ~(read_addr[3] | read_addr[2]);
    wire z0n  = ~(z & a0n);
    wire z1n  = ~(z & read_addr[0]);
    wire y10  = ~(a2n | read_addr[0]);
    wire y11  = ~(a2n | a0n);
    wire y20  = ~(a3n | read_addr[0]);
    wire y21  = ~(a3n | a0n);

    wire s0   = ~(x0n | z0n);
    wire s1   = ~(x0n | z1n);
    wire s2   = ~(x1n | z0n);
    wire s3   = ~(x1n | z1n);
    wire sn4  = ~(x0 & y10);
    wire sn5  = ~(x0 & y11);
    wire sn6  = ~(x1 & y10);
    wire sn7  = ~(x1 & y11);
    wire sn8  = ~(x0 & y20);
    wire sn9  = ~(x0 & y21);
    wire sn10 = ~(x1 & y20);
    wire sn11 = ~(x1 & y21);

    // ---------------- read mux ----------------
    wire [5:0] p0 = ~(~(n4  | {6{sn4}})  | ~(n5  | {6{sn5}}));
    wire [5:0] p1 = ~(~(n6  | {6{sn6}})  | ~(n7  | {6{sn7}}));
    wire [5:0] p2 = ~(~(n8  | {6{sn8}})  | ~(n9  | {6{sn9}}));
    wire [5:0] p3 = ~(~(n10 | {6{sn10}}) | ~(n11 | {6{sn11}}));

    wire [5:0] q0 = ~(p0 & ~(w0 & {6{s0}}));
    wire [5:0] q1 = ~(p1 & ~(w1 & {6{s1}}));
    wire [5:0] q2 = ~(p2 & ~(w2 & {6{s2}}));
    wire [5:0] q3 = ~(p3 & ~(w3 & {6{s3}}));

    wire [5:0] rd_next = ~(~(q0 | q1) & ~(q2 | q3));

    always @(posedge clk or negedge rst_n)
        if (!rst_n) read_data <= 6'd0;
        else        read_data <= rd_next;

endmodule
