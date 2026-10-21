
`timescale 1ns/1ps

module matmul_apb_8x8_tb;

    logic clk = 0;
    always #10 clk = ~clk;

    logic resetn, pe_resetn;
    logic [9:0] PADDR;
    logic PWRITE, PSEL, PENABLE;
    logic [15:0] PWDATA;
    wire [15:0] PRDATA;
    wire PREADY;

    integer pass_count = 0;
    integer fail_count = 0;

    localparam [9:0]
        REG_START    = 10'h000,
        REG_ADDR_A   = 10'h002,
        REG_ADDR_B   = 10'h004,
        REG_ADDR_C   = 10'h006,
        REG_STRIDE_A = 10'h008,
        REG_STRIDE_B = 10'h00A,
        REG_STRIDE_C = 10'h00C,
        REG_DONE     = 10'h00E,
        REG_FLAGS    = 10'h010;

    localparam [7:0]
        FP8_ONE   = 8'h30,
        FP8_EIGHT = 8'h60;

    // Part 4 DUT
    matrix_multiplication_apb_8x8 u_matmul (
        .PCLK(clk),
        .PRESETn(resetn),
        .PADDR(PADDR),
        .PWRITE(PWRITE),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWDATA(PWDATA),
        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .pe_resetn(pe_resetn),

        .bram_addr_a_ext(10'd0),
        .bram_rdata_a_ext(),
        .bram_wdata_a_ext(32'd0),
        .bram_we_a_ext(4'd0),

        .bram_addr_b_ext(10'd0),
        .bram_rdata_b_ext(),
        .bram_wdata_b_ext(32'd0),
        .bram_we_b_ext(4'd0),

        .bram_addr_c_ext(10'd0),
        .bram_rdata_c_ext(),
        .bram_wdata_c_ext(32'd0),
        .bram_we_c_ext(4'd0),

        .bram_addr_a_1_ext(10'd0),
        .bram_rdata_a_1_ext(),
        .bram_wdata_a_1_ext(32'd0),
        .bram_we_a_1_ext(4'd0),

        .bram_addr_b_1_ext(10'd0),
        .bram_rdata_b_1_ext(),
        .bram_wdata_b_1_ext(32'd0),
        .bram_we_b_1_ext(4'd0),

        .bram_addr_c_1_ext(10'd0),
        .bram_rdata_c_1_ext(),
        .bram_wdata_c_1_ext(32'd0),
        .bram_we_c_1_ext(4'd0),

        .bram_addr_a_2_ext(10'd0),
        .bram_rdata_a_2_ext(),
        .bram_wdata_a_2_ext(32'd0),
        .bram_we_a_2_ext(4'd0),

        .bram_addr_b_2_ext(10'd0),
        .bram_rdata_b_2_ext(),
        .bram_wdata_b_2_ext(32'd0),
        .bram_we_b_2_ext(4'd0),

        .bram_addr_c_2_ext(10'd0),
        .bram_rdata_c_2_ext(),
        .bram_wdata_c_2_ext(32'd0),
        .bram_we_c_2_ext(4'd0)
    );

    // =====================================================
    // APB WRITE
    // =====================================================

    task automatic apb_write(
        input logic [9:0] addr,
        input logic [15:0] data
    );
        @(negedge clk);
        PSEL = 1;
        PENABLE = 0;
        PWRITE = 1;
        PADDR = addr;
        PWDATA = data;

        @(negedge clk);
        PENABLE = 1;

        @(negedge clk);
        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 0;
        PWDATA = 0;

        $display("APB WRITE addr=%03h data=%04h",
                 addr, data);
    endtask

    // =====================================================
    // APB READ
    // =====================================================

    task automatic apb_read(
        input logic [9:0] addr,
        output logic [15:0] data
    );
        @(negedge clk);
        PSEL = 1;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = addr;

        @(negedge clk);
        PENABLE = 1;

        #1;
        data = PRDATA;

        @(negedge clk);
        PSEL = 0;
        PENABLE = 0;
        PADDR = 0;

        $display("APB READ addr=%03h data=%04h",
                 addr, data);
    endtask

    // =====================================================
    // RESET
    // =====================================================

    task automatic reset_design;
        @(negedge clk);

        resetn = 0;
        pe_resetn = 0;
        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 0;
        PWDATA = 0;

        repeat (4) @(negedge clk);

        resetn = 1;
        pe_resetn = 1;

        repeat (3) @(negedge clk);
    endtask

    // =====================================================
    // APB CONFIGURATION
    // =====================================================

    task automatic configure_apb;
        logic [15:0] value;

        apb_write(REG_ADDR_A, 16'd0);
        apb_write(REG_ADDR_B, 16'd0);
        apb_write(REG_ADDR_C, 16'd0);

        apb_write(REG_STRIDE_A, 16'd1);
        apb_write(REG_STRIDE_B, 16'd1);
        apb_write(REG_STRIDE_C, 16'd1);

        apb_read(REG_STRIDE_A, value);

        if (value === 16'd1) begin
            $display("PASS: APB stride readback");
            pass_count++;
        end
        else begin
            $display("FAIL: APB stride readback");
            fail_count++;
        end
    endtask

    // =====================================================
    // MATRIX INITIALIZATION
    // =====================================================

    task automatic initialize_matrix(
        input integer test_num
    );
        integer row, col;
        logic [31:0] a_low, a_high, b_word;

        for (row = 0; row < 8; row++) begin

            a_low = 0;
            a_high = 0;
            b_word = 32'h30303030;

            case (test_num)

                1: begin
                    // Ones x Ones
                    a_low = 32'h30303030;
                    a_high = 32'h30303030;
                end

                2: begin
                    // Identity x Ones
                    for (col = 0; col < 8; col++) begin
                        if (row == col) begin
                            if (col < 4)
                                a_low[col*8 +: 8] = FP8_ONE;
                            else
                                a_high[(col-4)*8 +: 8] = FP8_ONE;
                        end
                    end
                end

                3: begin
                    // Large FP8 values: overflow test
                    a_low = 32'h60606060;
                    a_high = 32'h60606060;
                    b_word = 32'h60606060;
                end

            endcase

            u_matmul.matrix_A.ram[row] = a_low;
            u_matmul.matrix_A_1.ram[row] = a_high;

            u_matmul.matrix_B.ram[row] = b_word;
            u_matmul.matrix_B_1.ram[row] = b_word;

            u_matmul.matrix_C.ram[row] = 0;
            u_matmul.matrix_C_1.ram[row] = 0;
        end
    endtask

    // =====================================================
    // CHECK MATRIX RESULTS
    // =====================================================

    task automatic check_results(
        input integer test_num
    );
        integer bank, row, col;
        logic [31:0] result_word;
        logic [7:0] actual, expected;

        expected = (test_num == 1)
                 ? FP8_EIGHT : FP8_ONE;

        for (bank = 0; bank < 2; bank++) begin
            for (row = 0; row < 8; row++) begin

                if (bank == 0)
                    result_word =
                        u_matmul.matrix_C.ram[row];
                else
                    result_word =
                        u_matmul.matrix_C_1.ram[row];

                $display(
                    "C bank=%0d row=%0d data=%08h",
                    bank, row, result_word
                );

                for (col = 0; col < 4; col++) begin
                    actual = result_word[col*8 +: 8];

                    if (actual === expected)
                        pass_count++;
                    else begin
                        $display(
                            "FAIL test=%0d bank=%0d row=%0d col=%0d got=%02h expected=%02h",
                            test_num, bank, row, col,
                            actual, expected
                        );
                        fail_count++;
                    end
                end
            end
        end
    endtask

    // =====================================================
    // RUN ONE TEST
    // =====================================================

    task automatic run_test(input integer test_num);

        logic [15:0] status;
        logic [15:0] flags;
        integer polls;
        bit completed;

        $display("");
        $display("==============================");
        $display("START TEST %0d", test_num);
        $display("==============================");

        reset_design();
        initialize_matrix(test_num);
        configure_apb();

        // Start through APB
        apb_write(REG_START, 16'd1);

        // Verify start register
        apb_read(REG_START, status);

        if (status[0] === 1'b1) begin
            $display("PASS: START register");
            pass_count++;
        end
        else begin
            $display("FAIL: START register");
            fail_count++;
        end

        // Poll DONE through APB
        completed = 0;

        for (polls = 0;
             polls < 200 && !completed;
             polls++) begin

            apb_read(REG_DONE, status);

            if (status[0] === 1'b1)
                completed = 1;
        end

        if (completed) begin

            $display(
                "PASS: DONE after %0d polls",
                polls
            );
            pass_count++;

            // Read exception flags through APB
            apb_read(REG_FLAGS, flags);

            $display(
                "Exception flags = %05b",
                flags[4:0]
            );

            if (test_num == 3) begin
                if (flags[4] === 1'b1) begin
                    $display("PASS: Exception asserted");
                    pass_count++;
                end
                else begin
                    $display("FAIL: Expected exception");
                    fail_count++;
                end
            end
            else begin
                if (flags[4:0] === 5'b00000) begin
                    $display("PASS: No exceptions");
                    pass_count++;
                end
                else begin
                    $display("FAIL: Unexpected exception");
                    fail_count++;
                end

                check_results(test_num);
            end
        end
        else begin
            $display("FAIL: DONE timeout");
            fail_count++;

            $display(
                "DEBUG TIMEOUT start=%b state=%0d launch=%b core_done=%b done=%b strideA=%0d",
                u_matmul.start,
                u_matmul.state,
                u_matmul.start_mat_mul,
                u_matmul.done_mat_mul,
                u_matmul.done,
                u_matmul.address_stride_a
            );
        end

        apb_write(REG_START, 16'd0);
        repeat (5) @(negedge clk);
    endtask

    // =====================================================
    // DEBUG MONITOR
    // =====================================================

    always @(posedge clk) begin
        if (resetn &&
            ((PSEL && PENABLE && PWRITE &&
              PADDR == REG_START) ||
             u_matmul.start_mat_mul ||
             u_matmul.done_mat_mul ||
             u_matmul.done)) begin

            $display(
                "DEBUG t=%0t start=%b state=%0d launch=%b core_done=%b done=%b strideA=%0d",
                $time,
                u_matmul.start,
                u_matmul.state,
                u_matmul.start_mat_mul,
                u_matmul.done_mat_mul,
                u_matmul.done,
                u_matmul.address_stride_a
            );
        end
    end

    // =====================================================
    // MAIN
    // =====================================================

    initial begin

        resetn = 0;
        pe_resetn = 0;
        PADDR = 0;
        PWRITE = 0;
        PSEL = 0;
        PENABLE = 0;
        PWDATA = 0;

        repeat (2) @(negedge clk);

        run_test(1);
        run_test(2);
        run_test(3);

        $display("");
        $display("==============================");
        $display("PART 4 FINAL SUMMARY");
        $display("PASS checks: %0d", pass_count);
        $display("FAIL checks: %0d", fail_count);
        $display("==============================");

        $finish;
    end

    // =====================================================
    // FSDB WAVEFORM
    // =====================================================

    initial begin
        $fsdbDumpfile("matmul_apb_8x8.fsdb");
        $fsdbDumpvars(0, matmul_apb_8x8_tb);
        $fsdbDumpMDA();
    end

endmodule
