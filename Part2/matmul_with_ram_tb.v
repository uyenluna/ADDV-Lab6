`timescale 1ns/1ns

module matmul_tb;

    reg clk;
    reg resetn;
    reg pe_resetn;
    reg start;

    wire done;
    wire [4:0] exception_flags;

    integer i;
    integer pass_count;
    integer fail_count;


    // ============================================================
    // DUT
    // ============================================================

    matrix_multiplication u_matmul(
        .clk(clk),
        .resetn(resetn),
        .pe_resetn(pe_resetn),

        .address_mat_a(10'b0),
        .address_mat_b(10'b0),
        .address_mat_c(10'b0),

        .address_stride_a(8'd1),
        .address_stride_b(8'd1),
        .address_stride_c(8'd1),

        .start(start),
        .done(done),

        .exception_flags(exception_flags)
    );


    // ============================================================
    // Clock Generation
    // 20 ns clock period
    // ============================================================

    initial begin
        clk = 0;

        forever begin
            #10 clk = ~clk;
        end
    end


    // ============================================================
    // Reset
    // ============================================================

    initial begin
        resetn = 0;
        pe_resetn = 0;

        #55;

        resetn = 1;
        pe_resetn = 1;
    end


    // ============================================================
    // FP8 TEST CASE 1: NO EXCEPTIONS
    //
    // FP8 e3m4:
    //
    // 1.0 = 8'h30
    // 4.0 = 8'h50
    //
    // Matrix A:
    //
    // 1  1  1  1
    // 1  1  1  1
    // 1  1  1  1
    // 1  1  1  1
    //
    // Matrix B:
    //
    // 1  1  1  1
    // 1  1  1  1
    // 1  1  1  1
    // 1  1  1  1
    //
    // Expected C = A x B:
    //
    // 4  4  4  4
    // 4  4  4  4
    // 4  4  4  4
    // 4  4  4  4
    //
    // Expected RAM value for every row:
    //
    // 32'h50505050
    //
    // Expected exception_flags:
    //
    // 5'b00000
    //
    // ============================================================

    initial begin

        for (i = 0; i < 4; i = i + 1) begin

            // Matrix A
            u_matmul.matrix_A.ram[i] =
                {8'h30, 8'h30, 8'h30, 8'h30};

            // Matrix B
            u_matmul.matrix_B.ram[i] =
                {8'h30, 8'h30, 8'h30, 8'h30};

        end

    end


    // ============================================================
    // Perform Test
    // ============================================================

    initial begin

        start = 0;

        pass_count = 0;
        fail_count = 0;

        // Wait until reset has completed
        #115;

        // Start matrix multiplication
        start = 1;

        // Wait until DUT reports completion
        @(posedge done);

        start = 0;

        // Allow RAM write/output logic to settle
        #100;


        // ========================================================
        // Display Results
        // ========================================================

        $display("");
        $display("==============================================");
        $display(" FP8 4x4 MATRIX MULTIPLICATION - TEST CASE 1 ");
        $display("==============================================");
        $display("");

        $display("Matrix C RAM contents:");
        $display("");

        $display(
            "C RAM[0] = %h",
            u_matmul.matrix_C.ram[0]
        );

        $display(
            "C RAM[1] = %h",
            u_matmul.matrix_C.ram[1]
        );

        $display(
            "C RAM[2] = %h",
            u_matmul.matrix_C.ram[2]
        );

        $display(
            "C RAM[3] = %h",
            u_matmul.matrix_C.ram[3]
        );

        $display("");

        $display(
            "Exception flags = %b",
            exception_flags
        );

        $display("");


        // ========================================================
        // Check Matrix C
        // Expected each RAM row = 4.0 4.0 4.0 4.0
        //                        = 50  50  50  50
        // ========================================================

        if (u_matmul.matrix_C.ram[0] === 32'h50505050) begin

            $display(
                "PASS: C RAM[0] = 50505050"
            );

            pass_count = pass_count + 1;

        end
        else begin

            $display(
                "FAIL: C RAM[0] = %h, expected 50505050",
                u_matmul.matrix_C.ram[0]
            );

            fail_count = fail_count + 1;

        end


        if (u_matmul.matrix_C.ram[1] === 32'h50505050) begin

            $display(
                "PASS: C RAM[1] = 50505050"
            );

            pass_count = pass_count + 1;

        end
        else begin

            $display(
                "FAIL: C RAM[1] = %h, expected 50505050",
                u_matmul.matrix_C.ram[1]
            );

            fail_count = fail_count + 1;

        end


        if (u_matmul.matrix_C.ram[2] === 32'h50505050) begin

            $display(
                "PASS: C RAM[2] = 50505050"
            );

            pass_count = pass_count + 1;

        end
        else begin

            $display(
                "FAIL: C RAM[2] = %h, expected 50505050",
                u_matmul.matrix_C.ram[2]
            );

            fail_count = fail_count + 1;

        end


        if (u_matmul.matrix_C.ram[3] === 32'h50505050) begin

            $display(
                "PASS: C RAM[3] = 50505050"
            );

            pass_count = pass_count + 1;

        end
        else begin

            $display(
                "FAIL: C RAM[3] = %h, expected 50505050",
                u_matmul.matrix_C.ram[3]
            );

            fail_count = fail_count + 1;

        end


        // ========================================================
        // Check Exception Flags
        // ========================================================

        if (exception_flags === 5'b00000) begin

            $display(
                "PASS: No FP exceptions detected"
            );

            pass_count = pass_count + 1;

        end
        else begin

            $display(
                "FAIL: Unexpected exception flags = %b",
                exception_flags
            );

            fail_count = fail_count + 1;

        end


        // ========================================================
        // Final Summary
        // ========================================================

        $display("");
        $display("==============================================");
        $display(
            " SUMMARY: %0d passed, %0d failed",
            pass_count,
            fail_count
        );
        $display("==============================================");
        $display("");

        #80;

        $finish;

    end


    // ============================================================
    // FSDB Waveform Dump
    // ============================================================

    initial begin
        $fsdbDumpfile("fp8_matmul.fsdb");
        $fsdbDumpvars(0, matmul_tb);
    end


endmodule