// Estimated 55 cells by hand count; this file has not been synthesized or simulated.
// dataOut is a separate output register: it is cleared by reset and loaded with the
// top entry on a pop.
// DIFFERENCE from the 56-cell version: after a push, dataOut no longer mirrors dataIn
// (it takes the previous top entry). After a pop of an empty stack its value is also
// unspecified and may differ. Valid pops, reset, EMPTY and FULL are intended to match
// cycle for cycle.
module LIFObuffer (
    input [3:0] dataIn,
    input RW,
    input EN,
    input Rst,
    input Clk,
    output reg EMPTY,
    output reg FULL,
    output reg [3:0] dataOut
);
    // s1 is the top of the stack (true polarity); s2n..s4n are stored inverted.
    // s4n is kept at one unless it holds a live entry, so s3n needs no pop gating.
    reg [3:0] s1, s2n, s3n, s4n;
    reg c2n, c3n; // count < 2, count < 3

    wire nr = ~Rst;
    wire j  = ~Rst & ~RW;       // push, not reset

    // Occupancy control
    wire f  = ~(nr & FULL);
    wire fn = ~EN | ~nr;        // active-low enable of FULL
    wire e  = ~EN | ~f;         // active-low enable of c3n
    wire t  = ~RW | ~c2n;
    wire h  = ~(RW & c3n);
    wire s2 = ~nr | ~h;
    wire p3 = ~RW & ~c3n;       // push with three or more entries

    // Stack shift: every enabled cycle except a push on a full stack.
    // p3 rejects a FULL flag left over from before a reset.
    wire q  = ~p3 | ~FULL;
    wire sn = ~EN | ~q;         // active-low enable of the stack

    always @(posedge Clk)
        if (EN) begin
            if (t) EMPTY <= Rst;
            else   EMPTY <= 1'b1;
        end

    always @(posedge Clk)
        if (EN) begin
            if (s2) c2n <= 1'b1;
            else    c2n <= EMPTY;
        end

    always @(posedge Clk)
        if (e) begin
        end else begin
            if (j) c3n <= c2n;
            else   c3n <= 1'b1;
        end

    always @(posedge Clk)
        if (fn) begin
        end else begin
            FULL <= p3;
        end

    always @(posedge Clk)
        if (EN) begin
            if (Rst) dataOut <= 4'b0000;
            else     dataOut <= s1;
        end

    // Data path: one mux leg goes through D, the other through sync set/reset
    wire [3:0] r1 = {4{~RW}} & ~dataIn;
    wire [3:0] d1 = {4{~RW}} | ~s2n;
    wire [3:0] m2 = {4{~RW}} | ~s3n;
    wire [3:0] d2 = {4{~RW}} & ~s1;
    wire [3:0] r3 = {4{~RW}} & ~s2n;

    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : g
            always @(posedge Clk)
                if (sn) begin
                end else begin
                    if (r1[i]) s1[i] <= 1'b0;
                    else       s1[i] <= d1[i];
                end

            always @(posedge Clk)
                if (sn) begin
                end else begin
                    if (m2[i]) s2n[i] <= d2[i];
                    else       s2n[i] <= 1'b1;
                end

            always @(posedge Clk)
                if (sn) begin
                end else begin
                    if (r3[i]) s3n[i] <= 1'b0;
                    else       s3n[i] <= s4n[i];
                end

            always @(posedge Clk)
                if (sn) begin
                end else begin
                    if (p3) s4n[i] <= s3n[i];
                    else    s4n[i] <= 1'b1;
                end
        end
    endgenerate
endmodule
