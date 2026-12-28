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

    // c: 3-bit Johnson counter holding the word count (000 = empty, 110 = full)
    // s0 is the top of stack and always drives dataOut; pushes and pops shift the slots
    reg [2:0] c;
    reg [3:0] s0, s1, s2, s3;

    wire empty = ~(c[2] | c[1] | c[0]);
    wire full  = c[2] & c[1] & ~c[0];
    wire go    = EN & (RW ? ~empty : ~full);

    always @* begin
        FULL    = full;
        EMPTY   = empty;
        dataOut = s0;
    end

    always @(posedge Clk) begin
        if (EN & Rst) begin
            c  <= 3'd0;
            s0 <= 4'h0;
            s1 <= 4'h0;
            s2 <= 4'h0;
            s3 <= 4'h0;
        end else if (go) begin
            c  <= RW ? {~c[0], c[2], c[1]} : {c[1], c[0], ~c[2]};
            s0 <= RW ? s1 : dataIn;
            s1 <= RW ? s2 : s0;
            s2 <= RW ? s3 : s1;
            s3 <= s2;
        end
    end

endmodule
