`timescale 1ns/1ps

module fp8_mac_tb;

    logic clk;
    logic reset;

    logic [7:0] a;
    logic [7:0] b;

    logic [7:0] out;
    logic [4:0] flags;

    fp8_mac dut (
        .clk(clk),
        .reset(reset),
        .a(a),
        .b(b),
        .out(out),
        .flags(flags)
    );

    // 10 ns clock
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin

        $fsdbDumpfile("fp8_mac.fsdb");
        $fsdbDumpvars(0, fp8_mac_tb);

        reset = 1;
        a = 8'h00;
        b = 8'h00;

        #12;
        reset = 0;

        // --------------------------------------------------
        // Accumulate:
        //
        // 1*1 + 1*1 + 1*1 + 1*1 = 4
        // --------------------------------------------------

        @(negedge clk);
        a = 8'h30;     // 1.0
        b = 8'h30;     // 1.0

        @(negedge clk);
        a = 8'h30;
        b = 8'h30;

        @(negedge clk);
        a = 8'h30;
        b = 8'h30;

        @(negedge clk);
        a = 8'h30;
        b = 8'h30;

        // Stop feeding useful products
        @(negedge clk);
        a = 8'h00;
        b = 8'h00;

        // Allow pipeline/accumulator to settle
        repeat (3) @(posedge clk);

        if (out === 8'h50)
            $display(
                "PASS: MAC accumulation result = %h (4.0)",
                out
            );
        else
            $display(
                "FAIL: MAC result = %h, expected 50 (4.0)",
                out
            );

        $finish;
    end

endmodule