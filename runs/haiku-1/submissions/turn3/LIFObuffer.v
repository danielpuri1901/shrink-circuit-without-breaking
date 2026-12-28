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
    wire shift;

    assign shift = EN & (RW ? ~u[0] : u[3]);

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
            u[0] <= Rst | (RW & u[1]);
            u[1] <= Rst | (RW ? u[2] : u[0]);
            u[2] <= Rst | (RW ? u[3] : u[1]);
            u[3] <= Rst | RW | u[2];
            dataOut <= s0 & {4{~Rst}};
        end
    end

    always @ (posedge Clk) begin
        if (EN & ~Rst) FULL <= ~(RW | u[2]);
    end

    always @* EMPTY = u[0];

endmodule
