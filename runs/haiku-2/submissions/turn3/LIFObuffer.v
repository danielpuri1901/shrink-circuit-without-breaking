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

    wire act   = EN & ~Rst;
    wire clr   = EN & Rst;
    wire full  = q[2] & ~q[0];
    wire empty = ~q[2] & ~q[0];
    wire push  = act & ~RW & ~full;
    wire pop   = act & RW & ~empty;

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
        else if (push && ~q[0])
            z0 <= dataIn;
    end

    always @(posedge Clk) begin
        if (push && q[0] && ~q[1])
            z1 <= dataIn;
    end

    always @(posedge Clk) begin
        if (push && q[1] && ~q[2])
            z2 <= dataIn;
    end

    always @(posedge Clk) begin
        if (push && q[2])
            z3 <= dataIn;
    end

    always @(*) begin
        EMPTY = empty;
        FULL  = full;
        if (~q[0])
            dataOut = z0;
        else if (~q[1])
            dataOut = z1;
        else if (~q[2])
            dataOut = z2;
        else
            dataOut = z3;
    end

endmodule
