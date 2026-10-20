`timescale 1ns/1ps

module fp8_add_tb;

    logic [7:0] a;
    logic [7:0] b;

    logic [7:0] result;
    logic [4:0] flags;

    integer pass_count;
    integer fail_count;

    fp8_add dut (
        .a(a),
        .b(b),
        .result(result),
        .flags(flags)
    );

    task automatic run_test(
        input logic [7:0] test_a,
        input logic [7:0] test_b,
        input logic [7:0] expected,
        input string name
    );
        begin

            a = test_a;
            b = test_b;

            #10;

            if (result === expected) begin
                $display(
                    "PASS: %s | a=%h b=%h result=%h",
                    name, a, b, result
                );

                pass_count = pass_count + 1;
            end
            else begin
                $display(
                    "FAIL: %s | a=%h b=%h result=%h expected=%h",
                    name, a, b, result, expected
                );

                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin

        pass_count = 0;
        fail_count = 0;

        $fsdbDumpfile("fp8_add.fsdb");
        $fsdbDumpvars(0, fp8_add_tb);

        // ------------------------------------------------------
        // Basic normal arithmetic
        // ------------------------------------------------------

        // 1.0 + 1.0 = 2.0
        run_test(
            8'h30, 8'h30, 8'h40,
            "1.0 + 1.0"
        );

        // 1.0 + 2.0 = 3.0
        run_test(
            8'h30, 8'h40, 8'h48,
            "1.0 + 2.0"
        );

        // 1.5 + 1.5 = 3.0
        run_test(
            8'h38, 8'h38, 8'h48,
            "1.5 + 1.5"
        );

        // ------------------------------------------------------
        // Different signs / subtraction behavior
        // ------------------------------------------------------

        // 2.0 + (-1.0) = 1.0
        run_test(
            8'h40, 8'hB0, 8'h30,
            "2.0 + (-1.0)"
        );

        // -2.0 + 1.0 = -1.0
        run_test(
            8'hC0, 8'h30, 8'hB0,
            "-2.0 + 1.0"
        );

        // 1.0 + (-1.0) = 0
        run_test(
            8'h30, 8'hB0, 8'h00,
            "Exact cancellation"
        );

        // ------------------------------------------------------
        // Zero
        // ------------------------------------------------------

        // 0 + 1.5 = 1.5
        run_test(
            8'h00, 8'h38, 8'h38,
            "0 + 1.5"
        );

        // ------------------------------------------------------
        // Infinity / NaN
        // ------------------------------------------------------

        // +Inf + 1.0 = +Inf
        run_test(
            8'h70, 8'h30, 8'h70,
            "Infinity + 1.0"
        );

        // +Inf + -Inf = NaN
        run_test(
            8'h70, 8'hF0, 8'h71,
            "Infinity + -Infinity"
        );

        // NaN + 1.0 = NaN
        run_test(
            8'h71, 8'h30, 8'h71,
            "NaN + 1.0"
        );

        // ------------------------------------------------------
        // Exponent alignment
        // ------------------------------------------------------

        // 2.0 + 0.5 = 2.5
        // 0.5 = 0x20, 2.5 = 0x44
        run_test(
            8'h40, 8'h20, 8'h44,
            "Alignment: 2.0 + 0.5"
        );

        // 4.0 + 1.0 = 5.0
        // 4.0 = 0x50, 5.0 = 0x54
        run_test(
            8'h50, 8'h30, 8'h54,
            "Alignment: 4.0 + 1.0"
        );

        // ------------------------------------------------------
        // Fractional subtraction + normalization
        // ------------------------------------------------------

        // 1.5 + (-1.0) = 0.5
        run_test(
            8'h38, 8'hB0, 8'h20,
            "Normalization: 1.5 + (-1.0)"
        );

        // 3.0 + (-2.0) = 1.0
        run_test(
            8'h48, 8'hC0, 8'h30,
            "Normalization: 3.0 + (-2.0)"
        );

        // ------------------------------------------------------
        // Negative arithmetic
        // ------------------------------------------------------

        // -1.5 + -1.5 = -3.0
        run_test(
            8'hB8, 8'hB8, 8'hC8,
            "-1.5 + -1.5"
        );

        // ------------------------------------------------------
        // Overflow
        // ------------------------------------------------------

        // 15.5 + 15.5 = 31.0, beyond largest finite e3m4
        // -> +Infinity
        // 15.5 = 0_110_1111 = 0x6F
        run_test(
            8'h6F, 8'h6F, 8'h70,
            "Overflow to Infinity"
        );

        // 1.0 + 0.265625
        //
        // 0.265625 = 1.0001 * 2^-2 = 0x11
        // exact sum = 1.265625
        //
        // nearest e3m4 values:
        // 1.25   = 0x34
        // 1.3125 = 0x35
        //
        // result should round to 1.25
        run_test(
            8'h30, 8'h11, 8'h34,
            "Rounding: 1.0 + 0.265625"
        );

        $display("");
        $display(
            "SUMMARY: %0d passed, %0d failed",
            pass_count,
            fail_count
        );

        $finish;
    end

endmodule