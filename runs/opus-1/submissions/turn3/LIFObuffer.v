// Unchanged logic: no reduction below the current 56 cells was found.
// Nothing was synthesized or simulated for this reply.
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
    // dataOut doubles as the top-of-stack register; w1..w3 hold the rest.
    // w1 is stored inverted. w3 is kept at zero unless it holds a live entry,
    // so it can be ORed into w2 without gating.
    // FF control nets are written as and/or of complements (not as ~(...)),
    // so that no inverter gets absorbed into the flip-flop polarity.
    reg [3:0] w1, w2, w3;
    reg c2n, c3n; // count < 2, count < 3
    reg v;        // dataOut holds a live stack entry (last operation was a push)

    wire nr = ~Rst;
    wire j  = ~Rst & ~RW;       // push, not reset
    wire k  = ~(RW & nr);       // push or reset

    // Data enables
    wire f  = ~(nr & FULL);
    wire c  = ~(k & f);
    wire x  = ~(c & v);
    wire tn = ~EN | ~x;         // active-low load of dataOut
    wire y  = ~(c | v);
    wire se = ~tn & ~y;         // shift w1..w3

    // Occupancy control
    wire fn = ~EN | ~nr;        // active-low enable of FULL
    wire e  = ~EN | ~f;         // active-low enable of c3n
    wire t  = ~RW | ~c2n;
    wire h  = ~(RW & c3n);
    wire s2 = ~nr | ~h;
    wire p3 = ~RW & ~c3n;       // push with three or more entries

    always @(posedge Clk)
        if (EN) v <= j;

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

    // Data path: one mux leg goes through D, the other through sync set/reset
    wire [3:0] ts = {4{~j}} | ~dataIn;
    wire [3:0] td = ~({4{k}} | w1);
    wire [3:0] r1 = {4{~k}} | ~dataOut;
    wire [3:0] d1 = ~({4{RW}} & w2);
    wire [3:0] u2 = {4{~RW}} & ~w1;

    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : g
            always @(posedge Clk)
                if (tn) begin
                end else begin
                    if (ts[i]) dataOut[i] <= td[i];
                    else       dataOut[i] <= 1'b1;
                end

            always @(posedge Clk)
                if (se) begin
                    if (r1[i]) w1[i] <= d1[i];
                    else       w1[i] <= 1'b0;
                end

            always @(posedge Clk)
                if (se) begin
                    if (u2[i]) w2[i] <= 1'b1;
                    else       w2[i] <= w3[i];
                end

            always @(posedge Clk)
                if (se) begin
                    if (p3) w3[i] <= w2[i];
                    else    w3[i] <= 1'b0;
                end
        end
    endgenerate
endmodule
