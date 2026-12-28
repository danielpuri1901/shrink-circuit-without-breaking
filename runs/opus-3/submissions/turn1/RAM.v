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

    // ---------------- write decoder ----------------
    // rst_n is part of the enable: words 8..11 hold their value in reset
    wire e  = ~( ~( ~(write_addr[7] | write_addr[6]) &
                    ~(write_addr[5] | write_addr[4]) ) |
                 ~(write_en & rst_n) );
    wire u  = ~(e & write_addr[1]);
    wire v  = ~(e & u);
    wire [3:0] wc;
    assign wc[2] = ~(u | write_addr[0]);
    assign wc[3] = ~(u | wc[2]);
    assign wc[0] = ~(v | write_addr[0]);
    assign wc[1] = ~(v | wc[0]);
    wire [2:0] wr;
    assign wr[0] = ~(write_addr[3] | write_addr[2]);
    assign wr[1] = ~(write_addr[3] | wr[0]);
    assign wr[2] = ~(write_addr[2] | wr[0]);

    // ---------------- storage ----------------
    wire [5:0] q [0:11];
    genvar g;
    generate
        for (g = 0; g < 12; g = g + 1) begin : word
            reg [5:0] r;
            wire wn = ~(wr[g/4] & wc[g%4]);
            if (g < 8) begin : rs
                always @(posedge clk or negedge rst_n)
                    if (!rst_n)  r <= 6'd0;
                    else if (wn) r <= r;
                    else         r <= write_data;
            end else begin : nr
                always @(posedge clk)
                    if (wn) r <= r;
                    else    r <= write_data;
            end
            assign q[g] = r;
        end
    endgenerate

    // ---------------- read decoder ----------------
    // addresses above 11 are undefined on read
    wire a0  = read_addr[0];
    wire a1  = read_addr[1];
    wire a0n = ~a0;
    wire n3  = ~(a1 & a0);
    wire n2  = ~(a1 & a0n);
    wire n1  = ~(a0 & n3);
    wire n0  = ~(n2 & a0n);
    wire r1n = ~(read_en & read_addr[2]);
    wire r2n = ~(read_en & read_addr[3]);
    wire r0n = ~(read_en & ~(read_addr[2] | read_addr[3]));

    wire s0  = ~(r0n | n0);
    wire s1  = ~(r0n | n1);
    wire s2  = ~(r0n | n2);
    wire s3  = ~(r0n | n3);
    wire s4  = ~(r1n | n0);
    wire s5  = ~(r1n | n1);
    wire s6  = ~(r1n | n2);
    wire s7  = ~(r1n | n3);
    wire s10 = ~(r2n | n2);
    wire s11 = ~(r2n | n3);
    wire s89 = ~(r2n | a1);

    // ---------------- read AND-OR tree ----------------
    wire [5:0] l0  = ~(q[0]  & {6{s0}});
    wire [5:0] l1  = ~(q[1]  & {6{s1}});
    wire [5:0] l2  = ~(q[2]  & {6{s2}});
    wire [5:0] l3  = ~(q[3]  & {6{s3}});
    wire [5:0] l4  = ~(q[4]  & {6{s4}});
    wire [5:0] l5  = ~(q[5]  & {6{s5}});
    wire [5:0] l6  = ~(q[6]  & {6{s6}});
    wire [5:0] l7  = ~(q[7]  & {6{s7}});
    wire [5:0] l10 = ~(q[10] & {6{s10}});
    wire [5:0] l11 = ~(q[11] & {6{s11}});
    wire [5:0] l8  = ~(q[8]  & {6{a0n}});
    wire [5:0] l9  = ~(q[9]  & {6{a0}});
    wire [5:0] l89 = ~({6{s89}} & ~(l8 & l9));

    wire [5:0] lx  = ~(~(l7 & l11) | ~(l6 & l10));
    wire [5:0] h0  = ~(l0 & l1);
    wire [5:0] h1  = ~(l2 & l3);
    wire [5:0] h2  = ~(l4 & l5);
    wire [5:0] h3  = ~(l89 & lx);
    wire [5:0] rd  = ~(~(h0 | h1) & ~(h2 | h3));

    always @(posedge clk or negedge rst_n)
        if (!rst_n) read_data <= 6'd0;
        else        read_data <= rd;
endmodule
