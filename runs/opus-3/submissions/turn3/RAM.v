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

    // ---------------- read decoder ----------------
    // read_en is folded into the column decode;
    // addresses above 11 are undefined on read
    wire ru = ~(read_en & read_addr[1]);
    wire rv = ~(read_en & ru);
    wire [3:0] rc;
    assign rc[2] = ~(ru | read_addr[0]);
    assign rc[3] = ~(ru | rc[2]);
    assign rc[0] = ~(rv | read_addr[0]);
    assign rc[1] = ~(rv | rc[0]);
    wire [2:0] rr;
    assign rr[0] = ~(read_addr[3] | read_addr[2]);
    assign rr[1] = read_addr[2];
    assign rr[2] = read_addr[3];

    // ---------------- storage and read gating ----------------
    // word 0 is stored true, all other words are stored inverted,
    // so the read tree alternates NAND/NOR without inverters
    wire [5:0] wdn = ~write_data;
    wire [5:0] l [0:11];
    genvar g;
    generate
        for (g = 0; g < 12; g = g + 1) begin : word
            reg [5:0] r;
            wire wn = ~(wr[g/4] & wc[g%4]);
            wire sn = ~(rr[g/4] & rc[g%4]);
            if (g == 0) begin : first
                wire s = ~sn;
                always @(posedge clk or negedge rst_n)
                    if (!rst_n)  r <= 6'd0;
                    else if (wn) r <= r;
                    else         r <= write_data;
                assign l[g] = ~(r & {6{s}});
            end else if (g < 8) begin : mid
                always @(posedge clk or negedge rst_n)
                    if (!rst_n)  r <= 6'h3f;
                    else if (wn) r <= r;
                    else         r <= wdn;
                assign l[g] = ~(r | {6{sn}});
            end else begin : hi
                always @(posedge clk)
                    if (wn) r <= r;
                    else    r <= wdn;
                assign l[g] = ~(r | {6{sn}});
            end
        end
    endgenerate

    // ---------------- read OR tree ----------------
    wire [5:0] a0 = ~(l[1] | l[2]);
    wire [5:0] q0 = ~(l[0] & a0);

    wire [5:0] b0 = ~(l[4] | l[5]);
    wire [5:0] b1 = ~(l[6] | l[7]);
    wire [5:0] q1 = ~(b0 & b1);

    wire [5:0] c0 = ~(l[8]  | l[9]);
    wire [5:0] c1 = ~(l[10] | l[11]);
    wire [5:0] q2 = ~(c0 & c1);

    wire [5:0] x = ~(q0 | l[3]);
    wire [5:0] y = ~(q1 | q2);

    always @(posedge clk or negedge rst_n)
        if (!rst_n) read_data <= 6'd0;
        else        read_data <= ~(x & y);
endmodule
