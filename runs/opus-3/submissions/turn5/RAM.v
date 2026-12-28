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
    wire e  = ~( ~( ~(write_addr[7] | write_addr[6]) &
                    ~(write_addr[5] | write_addr[4]) ) |
                 ~write_en );
    wire u  = ~(e & write_addr[1]);
    wire v  = ~(e & u);
    wire [3:0] wc;
    assign wc[2] = ~(u | write_addr[0]);
    assign wc[3] = ~(u | wc[2]);
    assign wc[0] = ~(v | write_addr[0]);
    assign wc[1] = ~(v | wc[0]);

    // rst_n is merged into the inverted row bit: words 8..11 hold their
    // value in reset, words 4..7 are held by their asynchronous reset
    wire t  = ~(write_addr[3] & rst_n);
    wire [2:0] wr;
    assign wr[0] = ~(write_addr[3] | write_addr[2]);
    assign wr[1] = write_addr[2] & t;
    assign wr[2] = ~(write_addr[2] | t);

    // ---------------- read decoder (active low) ----------------
    // read_en gates words 0..3 through the row select and
    // words 4..11 once, after their OR tree
    wire a0n = ~read_addr[0];
    wire a1n = ~read_addr[1];
    wire [3:0] cn;
    assign cn[0] = ~(a1n & a0n);
    assign cn[1] = ~(a1n & read_addr[0]);
    assign cn[2] = ~(read_addr[1] & a0n);
    assign cn[3] = ~(read_addr[1] & read_addr[0]);
    wire [2:0] rn;
    assign rn[0] = ~(read_en & ~(read_addr[2] | read_addr[3]));
    assign rn[1] = ~read_addr[2];
    assign rn[2] = ~read_addr[3];

    // ---------------- storage and read gating ----------------
    wire [5:0] l [0:11];
    genvar g;
    generate
        for (g = 0; g < 12; g = g + 1) begin : word
            reg [5:0] r;
            wire wn = ~(wr[g/4] & wc[g%4]);
            wire s  = ~(rn[g/4] | cn[g%4]);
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
            assign l[g] = ~(r & {6{s}});
        end
    endgenerate

    // ---------------- read OR tree ----------------
    wire [5:0] p0 = ~(l[0] & l[1]);
    wire [5:0] p1 = ~(l[2] & l[3]);
    wire [5:0] a  = ~(p0 | p1);

    wire [5:0] p2 = ~(l[4]  & l[5]);
    wire [5:0] p3 = ~(l[6]  & l[7]);
    wire [5:0] p4 = ~(l[8]  & l[9]);
    wire [5:0] p5 = ~(l[10] & l[11]);
    wire [5:0] q0 = ~(p2 | p3);
    wire [5:0] q1 = ~(p4 | p5);
    wire [5:0] h  = ~(q0 & q1);
    wire [5:0] b  = ~(h & {6{read_en}});

    always @(posedge clk or negedge rst_n)
        if (!rst_n) read_data <= 6'd0;
        else        read_data <= ~(a & b);
endmodule
