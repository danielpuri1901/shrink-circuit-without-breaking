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

    reg [3:0] s0, s1, s2, s3;
    reg [3:0] u;

    wire pop   = EN & RW;
    wire push  = EN & ~RW & u[3];
    wire shift = pop | push;

    wire [3:0] uPop  = {1'b1, u[3:1]};
    wire [3:0] uPush = {u[2:0], 1'b0};

    always @ (posedge Clk) begin
        if (shift) begin
            s0 <= RW ? s1 : dataIn;
            s1 <= RW ? s2 : s0;
            s2 <= RW ? s3 : s1;
            s3 <= s2;
        end
    end

    always @ (posedge Clk) begin
        if (EN) begin
            u       <= Rst ? 4'hF : (RW ? uPop : uPush);
            dataOut <= Rst ? 4'h0 : s0;
        end
    end

    always @ (posedge Clk) begin
        if (EN & ~Rst) FULL <= ~(RW | u[2]);
    end

    always @* EMPTY = u[0];

endmodule
