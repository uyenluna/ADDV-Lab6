
`timescale 1ns/1ps

module matmul_8x8_tb;

    reg clk;
    reg resetn;
    reg pe_resetn;
    reg start;

    wire done;
    wire [4:0] exception_flags;

    integer i;
    integer j;
    integer pass_count;
    integer fail_count;

    localparam logic [7:0] FP8_ZERO = 8'h00;
    localparam logic [7:0] FP8_ONE  = 8'h30;
    localparam logic [7:0] FP8_EIGHT = 8'h60;

    // ============================================================
    // DUT
    // ============================================================

    matrix_multiplication_8x8 u_matmul (
        .clk(clk),
        .resetn(resetn),
        .pe_resetn(pe_resetn),

        .address_mat_a(10'd0),
        .address_mat_b(10'd0),
        .address_mat_c(10'd0),

        .address_stride_a(8'd1),
        .address_stride_b(8'd1),
        .address_stride_c(8'd1),

        .start(start),
        .done(done),
        .exception_flags(exception_flags)
    );

    // ============================================================
    // Clock: 20 ns period
    // ============================================================

    initial clk = 1'b0;
    always #10 clk = ~clk;

    // ============================================================
    // Initialize both input RAM banks
    // ============================================================

    task automatic initialize_ones;
        integer row;
        begin
            for (row = 0; row < 8; row = row + 1) begin
                u_matmul.matrix_A.ram[row]   = 32'h30303030;
                u_matmul.matrix_A_1.ram[row] = 32'h30303030;

                u_matmul.matrix_B.ram[row]   = 32'h30303030;
                u_matmul.matrix_B_1.ram[row] = 32'h30303030;

                u_matmul.matrix_C.ram[row]   = 32'h00000000;
                u_matmul.matrix_C_1.ram[row] = 32'h00000000;
            end
        end
    endtask

    // ============================================================
    // Initialize A = identity, B = all ones
    // ============================================================

    task automatic initialize_identity;
        integer row;
        integer col;
        reg [31:0] a_low;
        reg [31:0] a_high;
        begin
            for (row = 0; row < 8; row = row + 1) begin
                a_low = 32'h00000000;
                a_high = 32'h00000000;

                for (col = 0; col < 8; col = col + 1) begin
                    if (row == col) begin
                        if (col < 4)
                            a_low[col*8 +: 8] = FP8_ONE;
                        else
                            a_high[(col-4)*8 +: 8] = FP8_ONE;
                    end
                end

                u_matmul.matrix_A.ram[row]   = a_low;
                u_matmul.matrix_A_1.ram[row] = a_high;

                u_matmul.matrix_B.ram[row]   = 32'h30303030;
                u_matmul.matrix_B_1.ram[row] = 32'h30303030;

                u_matmul.matrix_C.ram[row]   = 32'h00000000;
                u_matmul.matrix_C_1.ram[row] = 32'h00000000;
            end
        end
    endtask

    // ============================================================
    // Reset and start one multiplication
    // ============================================================

    task automatic run_multiplication;
        integer cycles;
        begin
            @(negedge clk);
            resetn = 1'b0;
            pe_resetn = 1'b0;
            start = 1'b0;

            repeat (4) @(negedge clk);

            resetn = 1'b1;
            pe_resetn = 1'b1;

            repeat (3) @(negedge clk);

            start = 1'b1;
            @(negedge clk);
            start = 1'b0;

            cycles = 0;

            while (done !== 1'b1 && cycles < 200) begin
                @(negedge clk);
                cycles = cycles + 1;
            end

            if (done !== 1'b1) begin
                $display("FAIL: Timed out waiting for done");
                fail_count = fail_count + 1;
            end
            else begin
                $display("Multiplication completed after %0d cycles",
                         cycles);
            end

            repeat (5) @(negedge clk);
        end
    endtask

    // ============================================================
    // Check all 64 output values
    // ============================================================

    task automatic check_matrix;
        input [7:0] expected_value;
        input integer test_number;

        integer row;
        integer col;
        reg [31:0] actual_low;
        reg [31:0] actual_high;
        reg [7:0] actual_value;

        begin
            $display("");
            $display("========================================");
            $display(" TEST CASE %0d RESULTS", test_number);
            $display("========================================");

            for (row = 0; row < 8; row = row + 1) begin
                actual_low = u_matmul.matrix_C.ram[row];
                actual_high = u_matmul.matrix_C_1.ram[row];

                $display("C row %0d: %h %h",
                         row, actual_low, actual_high);

                for (col = 0; col < 8; col = col + 1) begin
                    if (col < 4)
                        actual_value = actual_low[col*8 +: 8];
                    else
                        actual_value = actual_high[(col-4)*8 +: 8];

                    if (actual_value === expected_value) begin
                        pass_count = pass_count + 1;
                    end
                    else begin
                        $display(
                            "FAIL: C[%0d][%0d] = %h, expected %h",
                            row, col, actual_value, expected_value
                        );
                        fail_count = fail_count + 1;
                    end
                end
            end

            if (exception_flags === 5'b00000) begin
                $display("PASS: No FP exceptions detected");
                pass_count = pass_count + 1;
            end
            else begin
                $display("FAIL: Exception flags = %b",
                         exception_flags);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================

    initial begin
        resetn = 1'b0;
        pe_resetn = 1'b0;
        start = 1'b0;

        pass_count = 0;
        fail_count = 0;

        // Test 1: all ones x all ones
        $display("");
        $display("TEST 1: All ones x all ones");

        initialize_ones();
        run_multiplication();
        check_matrix(FP8_EIGHT, 1);

        // Test 2: identity x all ones
        $display("");
        $display("TEST 2: Identity x all ones");

        initialize_identity();
        run_multiplication();
        check_matrix(FP8_ONE, 2);

        $display("");
        $display("========================================");
        $display(" FINAL TEST SUMMARY");
        $display("========================================");
        $display("PASS checks: %0d", pass_count);
        $display("FAIL checks: %0d", fail_count);

        if (fail_count == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED");

        $finish;
    end

endmodule
