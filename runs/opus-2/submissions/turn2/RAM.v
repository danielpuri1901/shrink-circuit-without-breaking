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

    // storage: entries 0-7 are reset, entries 8-11 are not
    reg [5:0] r0, r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11;

    // write qualifier, active low
    wire wz0 = ~(write_addr[7] | write_addr[6]);
    wire wz1 = ~(write_addr[5] | write_addr[4]);
    wire wzn = ~(wz0 & wz1);
    wire wcn = ~(write_en & rst_n);
    wire w   = ~(wzn | wcn);
    wire wn  = ~w;

    // active-low group selects, qualified
    wire j3  = ~(write_addr[3] | wn);
    wire j2  = ~(write_addr[2] | wn);
    wire g0n = ~(j3 & j2);
    wire g1n = ~(j3 & write_addr[2]);
    wire g2n = ~(j2 & write_addr[3]);

    // active-low decode of the two low address bits
    wire wa0n = ~write_addr[0];
    wire wa1n = ~write_addr[1];
    wire [3:0] wl;
    assign wl[0] = ~(wa1n & wa0n);
    assign wl[1] = ~(wa1n & write_addr[0]);
    assign wl[2] = ~(write_addr[1] & wa0n);
    assign wl[3] = ~(write_addr[1] & write_addr[0]);

    // active-high entry enables
    wire [3:0] e0 = ~({4{g0n}} | wl);
    wire [3:0] e1 = ~({4{g1n}} | wl);
    wire [3:0] e2 = ~({4{g2n}} | wl);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r0 <= 6'd0;
            r1 <= 6'd0;
            r2 <= 6'd0;
            r3 <= 6'd0;
            r4 <= 6'd0;
            r5 <= 6'd0;
            r6 <= 6'd0;
            r7 <= 6'd0;
        end
        else begin
            if (e0[0]) r0 <= write_data;
            if (e0[1]) r1 <= write_data;
            if (e0[2]) r2 <= write_data;
            if (e0[3]) r3 <= write_data;
            if (e1[0]) r4 <= write_data;
            if (e1[1]) r5 <= write_data;
            if (e1[2]) r6 <= write_data;
            if (e1[3]) r7 <= write_data;
        end
    end

    always @(posedge clk) begin
        if (e2[0]) r8  <= write_data;
        if (e2[1]) r9  <= write_data;
        if (e2[2]) r10 <= write_data;
        if (e2[3]) r11 <= write_data;
    end

    // read decode (addresses above 11 are undefined)
    wire ra0n = ~read_addr[0];
    wire ra1n = ~read_addr[1];
    wire ra2n = ~read_addr[2];
    wire [3:0] ln;
    assign ln[0] = ~(ra1n & ra0n);
    assign ln[1] = ~(ra1n & read_addr[0]);
    assign ln[2] = ~(read_addr[1] & ra0n);
    assign ln[3] = ~(read_addr[1] & read_addr[0]);

    wire bn  = ~(read_en & read_addr[3]);
    wire ren = ~read_en;
    wire ga  = ~(read_addr[3] | ren);

    wire [3:0] s0 = ~({4{read_addr[2]}} | ln);
    wire [3:0] s1 = ~({4{ra2n}} | ln);
    wire [3:0] s2 = ~({4{bn}} | ln);

    // read mux as an alternating NAND/NOR tree
    wire [5:0] p0 = ~(~(r0  & {6{s0[0]}}) & ~(r1  & {6{s0[1]}}));
    wire [5:0] p1 = ~(~(r2  & {6{s0[2]}}) & ~(r3  & {6{s0[3]}}));
    wire [5:0] p2 = ~(~(r4  & {6{s1[0]}}) & ~(r5  & {6{s1[1]}}));
    wire [5:0] p3 = ~(~(r6  & {6{s1[2]}}) & ~(r7  & {6{s1[3]}}));
    wire [5:0] p4 = ~(~(r8  & {6{s2[0]}}) & ~(r9  & {6{s2[1]}}));
    wire [5:0] p5 = ~(~(r10 & {6{s2[2]}}) & ~(r11 & {6{s2[3]}}));

    wire [5:0] q0 = ~(p0 | p1);
    wire [5:0] q1 = ~(p2 | p3);
    wire [5:0] q2 = ~(p4 | p5);
    wire [5:0] x  = ~(q0 & q1);
    wire [5:0] y  = ~(x & {6{ga}});

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= 6'd0;
        else
            read_data <= ~(y & q2);
    end
endmodule
