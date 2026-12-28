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

    // q: Johnson-coded count (000=0, 001=1, 011=2, 111=3, 110=4 full)
    reg [2:0] q;
    reg [3:0] z0, z1, z2, z3;

    wire go    = EN & ~Rst;
    wire clr   = EN & Rst;
    wire pr    = go & ~RW;
    // Only states 000,001,011,111,110 are reachable.
    wire full  = q[1] & ~q[0];
    wire empty = ~q[1] & ~q[0];
    wire push  = pr & ~full;
    wire pop   = go & RW & ~empty;

    // Read-slot selects (one-hot over reachable states)
    wire s1 = q[0] & ~q[1];
    wire s2 = q[1] & ~q[2];
    wire s3 = q[0] & q[2];

    // Slot write enables
    wire wr0 = pr & empty;
    wire wr1 = pr & s1;
    wire wr2 = pr & s2;
    wire wr3 = pr & s3;

    always @(posedge Clk) begin
        if (clr)
            q <= 3'b000;
        else if (push)
            q <= {q[1], q[0], ~q[2]};
        else if (pop)
            q <= {~q[0], q[2], q[1]};
    end

    always @(posedge Clk) begin
        if (clr)
            z0 <= 4'd0;
        else if (wr0)
            z0 <= dataIn;
    end

    always @(posedge Clk) begin
        if (wr1)
            z1 <= dataIn;
    end

    always @(posedge Clk) begin
        if (wr2)
            z2 <= dataIn;
    end

    always @(posedge Clk) begin
        if (wr3)
            z3 <= dataIn;
    end

    always @(*) begin
        EMPTY = empty;
        FULL  = full;
        dataOut = ({4{~q[0]}} & z0)
                | ({4{s1}}    & z1)
                | ({4{s2}}    & z2)
                | ({4{s3}}    & z3);
    end

endmodule
