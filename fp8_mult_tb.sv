`timescale 1ns/1ps

module fp8_mult_tb;

    logic [7:0] a;
    logic [7:0] b;

    logic [7:0] result;
    logic [4:0] flags;

    fp8_mult dut (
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

            if (result === expected)
                $display("PASS: %s | a=%h b=%h result=%h",
                         name, a, b, result);
            else
                $display("FAIL: %s | a=%h b=%h result=%h expected=%h",
                         name, a, b, result, expected);
        end
    endtask

    initial begin

        $fsdbDumpfile("fp8_mult.fsdb");
        $fsdbDumpvars(0, fp8_mult_tb);

        // 1.0 * 1.0 = 1.0
        run_test(8'h30, 8'h30, 8'h30,
                 "1.0 * 1.0");

        // 2.0 * 2.0 = 4.0
        run_test(8'h40, 8'h40, 8'h50,
                 "2.0 * 2.0");

        // -1.0 * 2.0 = -2.0
        run_test(8'hB0, 8'h40, 8'hC0,
                 "-1.0 * 2.0");

        // 1.0 * 0 = 0
        run_test(8'h30, 8'h00, 8'h00,
                 "1.0 * 0");

        // Infinity * 2.0 = Infinity
        run_test(8'h70, 8'h40, 8'h70,
                 "Infinity * 2.0");

        // 0 * Infinity = NaN
        run_test(8'h00, 8'h70, 8'h71,
                 "0 * Infinity");

        // 1.5 * 2.0 = 3.0
        // 1.5 = 0_011_1000 = 0x38
        // 3.0 = 0_100_1000 = 0x48
        run_test(8'h38, 8'h40, 8'h48,
                 "1.5 * 2.0");

        // 1.5 * 1.5 = 2.25
        // 2.25 = 0_100_0010 = 0x42
        run_test(8'h38, 8'h38, 8'h42,
                 "1.5 * 1.5");

        // -1.5 * -2.0 = +3.0
        run_test(8'hB8, 8'hC0, 8'h48,
                 "-1.5 * -2.0");

        // NaN * 1.0 = NaN
        run_test(8'h71, 8'h30, 8'h71,
                 "NaN * 1.0");

        // 1.0625 * 1.0625 = 1.12890625
        // Nearest e3m4 value = 1.125 = 0x32
        run_test(8'h31, 8'h31, 8'h32,
                 "Rounding: 1.0625 * 1.0625");

        $finish;
    end

endmodule