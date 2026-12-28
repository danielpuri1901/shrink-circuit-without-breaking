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
    // Only words 9 and 10 are stored inverted; this gives every leaf of the
    // read tree the right polarity for alternating NAND/NOR levels.
    reg [5:0] w0, w1, w2, w3, w4, w5, w6, w7, w8, w11;
    reg [5:0] n9, n10;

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
    always @(posedge clk) if (e11) w11 <= write_data;

    // Inverted words: the data bit acts as a synchronous clear of a
    // constant one, so no data inverters are needed.
    genvar i;
    generate
        for (i = 0; i < 6; i = i + 1) begin : inv_words
            always @(posedge clk)
                if (e9) begin
                    if (write_data[i]) n9[i] <= 1'b0;
                    else               n9[i] <= 1'b1;
                end
            always @(posedge clk)
                if (e10) begin
                    if (write_data[i]) n10[i] <= 1'b0;
                    else               n10[i] <= 1'b1;
                end
        end
    endgenerate

    // ---------------- read decode ----------------
    wire z    = ~(read_addr[3] | read_addr[2]);
    wire r0_n = ~(read_en & z);
    wire r1_n = ~(read_en & read_addr[2]);
    wire r2_n = ~(read_en & read_addr[3]);

    wire c3_n = ~(read_addr[1] & read_addr[0]);
    wire c1_n = ~(read_addr[0] & c3_n);
    wire c2_n = ~(read_addr[1] & c3_n);
    wire c0_n = read_addr[1] | read_addr[0];

    wire s0   = ~(r0_n | c0_n);
    wire s1   = ~(r0_n | c1_n);
    wire s2   = ~(r0_n | c2_n);
    wire s3   = ~(r0_n | c3_n);
    wire s4   = ~(r1_n | c0_n);
    wire s5   = ~(r1_n | c1_n);
    wire s6   = ~(r1_n | c2_n);
    wire s7   = ~(r1_n | c3_n);
    wire s8   = ~(r2_n | c0_n);
    wire sn9  = r2_n | c1_n;
    wire sn10 = r2_n | c2_n;
    wire s11  = ~(r2_n | c3_n);

    // ---------------- read mux ----------------
    wire [5:0] p0 = ~(~(w4 & {6{s4}}) & ~(w7  & {6{s7}}));
    wire [5:0] p1 = ~(~(w8 & {6{s8}}) & ~(w11 & {6{s11}}));
    wire [5:0] c  = ~(p0 | ~(n9  | {6{sn9}}));
    wire [5:0] d  = ~(p1 | ~(n10 | {6{sn10}}));
    wire [5:0] cd = ~(c & d);

    wire [5:0] a  = ~(~(w0 & {6{s0}}) & ~(w1 & {6{s1}}));
    wire [5:0] b  = ~(~(w2 & {6{s2}}) & ~(w3 & {6{s3}}));
    wire [5:0] e  = ~(~(w5 & {6{s5}}) & ~(w6 & {6{s6}}));

    wire [5:0] rd_next = ~(~(a | b) & ~(cd | e));

    always @(posedge clk or negedge rst_n)
        if (!rst_n) read_data <= 6'd0;
        else        read_data <= rd_next;

endmodule
