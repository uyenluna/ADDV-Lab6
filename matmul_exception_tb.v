`timescale 1ns/1ns

module matmul_exception_tb;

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
    // FP8 TEST CASE 2: EXCEPTION TEST
    //
    // FP8 e3m4:
    //
    // 0.0       = 8'h00
    // 1.0       = 8'h30
    // +Infinity = 8'h70
    // NaN       = 8'h71 (canonical NaN used by this design)
    //
    // Both matrices begin filled with 1.0.
    //
    // One pair is then changed to:
    //
    // A[0][0] = +Infinity
    // B[0][0] = 0
    //
    // This causes:
    //
    // +Infinity * 0 = NaN
    //
    // Therefore at least one floating-point exception should
    // occur inside the systolic array.
    //
    // Expected:
    //
    // exception_flags != 5'b00000
    //
    // ============================================================

    initial begin

        // Start with A and B filled with FP8 1.0
        for (i = 0; i < 4; i = i + 1) begin

            u_matmul.matrix_A.ram[i] =
                {8'h30, 8'h30, 8'h30, 8'h30};

            u_matmul.matrix_B.ram[i] =
                {8'h30, 8'h30, 8'h30, 8'h30};

        end


        // --------------------------------------------------------
        // Introduce one invalid FP operation
        //
        // The original testbench stores A[0][0] and B[0][0]
        // in the least-significant byte of RAM[0].
        // --------------------------------------------------------

        u_matmul.matrix_A.ram[0][7:0] = 8'h70; // +Infinity
        u_matmul.matrix_B.ram[0][7:0] = 8'h00; // 0.0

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

        // Deassert start away from active clock edge
        @(negedge clk);
        start = 0;

        // Allow pending BRAM writes to complete
        repeat (3) @(posedge clk);


        // ========================================================
        // Display Results
        // ========================================================

        $display("");
        $display("==============================================");
        $display(" FP8 4x4 MATRIX MULTIPLICATION - TEST CASE 2 ");
        $display("              EXCEPTION TEST                  ");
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
        // Check Exception Flag
        //
        // At least one exception flag must be asserted.
        // ========================================================

        if (exception_flags !== 5'b00000) begin

            $display(
                "PASS: FP exception successfully detected"
            );

            pass_count = pass_count + 1;

        end
        else begin

            $display(
                "FAIL: Expected an FP exception, but flags = 00000"
            );

            fail_count = fail_count + 1;

        end


        // ========================================================
        // Check that NaN propagated into the affected result
        //
        // A NaN in e3m4 has:
        //
        // exponent = 111
        // fraction != 0000
        //
        // We do not require one specific NaN payload here.
        // ========================================================

        if ((u_matmul.matrix_C.ram[0][6:4] == 3'b111) &&
            (u_matmul.matrix_C.ram[0][3:0] != 4'b0000)) begin

            $display(
                "PASS: NaN propagated to affected matrix result"
            );

            pass_count = pass_count + 1;

        end
        else begin

            $display(
                "WARNING: C RAM[0][7:0] = %h is not NaN",
                u_matmul.matrix_C.ram[0][7:0]
            );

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

        $fsdbDumpfile("fp8_matmul_exception.fsdb");

        $fsdbDumpvars(
            0,
            matmul_exception_tb
        );

    end


endmodule