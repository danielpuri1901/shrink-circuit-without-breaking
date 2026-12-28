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

    // S = stack pointer minus one (mod 8). S=3 means empty, S=7 means full.
    reg [2:0] S;
    reg [3:0] m0, m1, m2, m3;

    wire act   = EN & ~Rst;
    wire empty = S[1] & S[0] & ~S[2];
    wire push  = act & ~RW & ~S[2];
    wire pop   = act & RW & ~empty;
    wire clr   = EN & Rst;

    always @(posedge Clk) begin
        if (clr)
            S <= 3'd3;
        else if (push)
            S <= S - 3'd1;
        else if (pop)
            S <= S + 3'd1;
    end

    always @(posedge Clk) begin
        if (push && ~S[1] && ~S[0]) m0 <= dataIn;
        if (push && ~S[1] &&  S[0]) m1 <= dataIn;
        if (push &&  S[1] && ~S[0]) m2 <= dataIn;
    end

    always @(posedge Clk) begin
        if (clr)
            m3 <= 4'd0;
        else if (push && S[1] && S[0])
            m3 <= dataIn;
    end

    always @(*) begin
        EMPTY = empty;
        FULL  = S[2];
        case (S[1:0])
            2'd0: dataOut = m0;
            2'd1: dataOut = m1;
            2'd2: dataOut = m2;
            default: dataOut = m3;
        endcase
    end

endmodule
