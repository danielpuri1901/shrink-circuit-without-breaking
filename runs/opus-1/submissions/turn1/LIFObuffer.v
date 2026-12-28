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
    // w1 is stored inverted.
    reg [3:0] w1, w2, w3;
    reg c2, c3;   // count >= 2, count >= 3
    reg v;        // dataOut holds a live stack entry (last operation was a push)

    wire nr = ~Rst;
    wire j  = ~(Rst | RW);      // push, not reset
    wire k  = ~(RW & nr);       // push or reset

    // Data enables
    wire a  = ~(RW | FULL);
    wire c  = ~(Rst | a);
    wire x  = ~(c & v);
    wire tn = ~(EN & x);        // active-low load of dataOut
    wire y  = ~(c | v);
    wire se = ~(tn | y);        // shift w1..w3

    // Occupancy control
    wire fn  = ~(EN & nr);      // active-low enable of FULL
    wire e_d = ~(nr & c2);
    wire q2  = ~(k | c3);
    wire d2  = ~(EMPTY | q2);
    wire q3  = ~(k | FULL);
    wire r3  = ~(Rst | q3);

    always @(posedge Clk)
        if (EN) v <= j;

    always @(posedge Clk)
        if (EN) begin
            if (j) EMPTY <= 1'b0;
            else   EMPTY <= e_d;
        end

    always @(posedge Clk)
        if (EN) begin
            if (Rst) c2 <= 1'b0;
            else     c2 <= d2;
        end

    always @(posedge Clk)
        if (EN) begin
            if (r3) c3 <= c2;
            else    c3 <= 1'b0;
        end

    always @(posedge Clk)
        if (fn) begin
        end else begin
            if (RW) FULL <= 1'b0;
            else    FULL <= c3;
        end

    // Data path: one mux leg goes through D, the other through sync set/reset
    wire [3:0] ts = ~({4{j}} & dataIn);
    wire [3:0] td = ~({4{k}} | w1);
    wire [3:0] r1 = ~({4{k}} & dataOut);
    wire [3:0] d1 = ~({4{RW}} & w2);
    wire [3:0] s2 = ~({4{RW}} & w3);
    wire [3:0] e2 = ~({4{RW}} | w1);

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
                    if (s2[i]) w2[i] <= e2[i];
                    else       w2[i] <= 1'b1;
                end

            always @(posedge Clk)
                if (se) w3[i] <= w2[i];
        end
    endgenerate
endmodule
