`timescale 1ns/1ns
module multi_pipe_8bit#(
    parameter size = 8
)(
    input clk,
    input rst_n,
    input mul_en_in,
    input [size-1:0] mul_a,
    input [size-1:0] mul_b,
    output reg mul_en_out,
    output reg [size*2-1:0] mul_out
);

    reg [2:0]        en_pipe;
    reg [size-1:0]   a_reg;
    reg [size-1:0]   b_reg;
    reg [size*2-1:0] p1;
    reg [size*2-1:0] p2;

    reg [size*2-1:0] prod;
    reg [size-1:0]   acc;
    reg [size-1:0]   sv;
    reg              c;
    reg              x;
    reg              g;
    reg              pp;
    integer          i, j;

    always @(*) begin
        prod[0] = a_reg[0] & b_reg[0];
        acc     = {1'b0, a_reg[size-1:1] & {(size-1){b_reg[0]}}};
        for (i = 1; i < size; i = i + 1) begin
            c = 1'b0;
            for (j = 0; j < size; j = j + 1) begin
                pp    = a_reg[j] & b_reg[i];
                x     = acc[j] ^ pp;
                g     = acc[j] & pp;
                sv[j] = x ^ c;
                c     = g | (x & c);
            end
            prod[i] = sv[0];
            acc     = {c, sv[size-1:1]};
        end
        prod[size*2-1:size] = acc;
    end

    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            en_pipe    <= 'd0;
            mul_en_out <= 'd0;
            a_reg      <= 'd0;
            b_reg      <= 'd0;
            p1         <= 'd0;
            p2         <= 'd0;
            mul_out    <= 'd0;
        end
        else begin
            en_pipe    <= {en_pipe[1:0], mul_en_in};
            mul_en_out <= en_pipe[2];
            a_reg      <= mul_a;
            b_reg      <= mul_b;
            p1         <= prod;
            p2         <= p1;
            mul_out    <= p2;
        end

endmodule
