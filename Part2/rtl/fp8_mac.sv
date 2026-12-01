`timescale 1ns/1ps

module fp8_mac (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] a,
    input  logic [7:0] b,

    output logic [7:0] out,
    output logic [4:0] flags
);

    // Registered operands
    logic [7:0] a_flop;
    logic [7:0] b_flop;

    // Multiplier outputs
    logic [7:0] mult_result;
    logic [4:0] mult_flags;

    // Adder outputs
    logic [7:0] add_result;
    logic [4:0] add_flags;

    // Combinational FP8 multiplication
    fp8_mult u_mult (
        .a(a_flop),
        .b(b_flop),
        .result(mult_result),
        .flags(mult_flags)
    );

    // Combinational FP8 accumulation
    fp8_add u_add (
        .a(out),
        .b(mult_result),
        .result(add_result),
        .flags(add_flags)
    );

    always_ff @(posedge clk) begin
        if (reset) begin
            a_flop <= 8'h00;
            b_flop <= 8'h00;
            out    <= 8'h00;
            flags  <= 5'b00000;
        end
        else begin
            a_flop <= a;
            b_flop <= b;

            out <= add_result;

            // Preserve any exception that occurred during the MAC
            flags <= flags | mult_flags | add_flags;
        end
    end

endmodule