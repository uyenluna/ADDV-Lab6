`timescale 1ns/1ps
module testbench;
    import uvm_pkg::*;
    import matmul_test_pkg::*;
    `include "uvm_macros.svh"
    logic clk = 0;
    always #10 clk = ~clk;
    logic resetn = 0;
    logic pe_resetn = 0;
    apb_if apb(clk, resetn);
    matrix_multiplication_apb_8x8 u_matmul (
        .PCLK(clk),
        .PRESETn(resetn),
        .PADDR(apb.PADDR),
        .PWRITE(apb.PWRITE),
        .PSEL(apb.PSEL),
        .PENABLE(apb.PENABLE),
        .PWDATA(apb.PWDATA),
        .PRDATA(apb.PRDATA),
        .PREADY(apb.PREADY),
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
    initial begin
        // Same direct RAM loading mechanism and FP8 ones pattern as Lab 3.
        for (int row=0; row<8; row++) begin
            u_matmul.matrix_A.ram[row] = 32'h30303030;
            u_matmul.matrix_A_1.ram[row] = 32'h30303030;
            u_matmul.matrix_B.ram[row] = 32'h30303030;
            u_matmul.matrix_B_1.ram[row] = 32'h30303030;
            u_matmul.matrix_C.ram[row] = 0;
            u_matmul.matrix_C_1.ram[row] = 0;
        end
        repeat(4) @(negedge clk);
        resetn = 1;
        pe_resetn = 1;
    end

    initial begin
        uvm_config_db#(virtual apb_if)::set(null,"uvm_test_top*","apb_vif",apb);
        run_test("matmul_test");
    end
    initial begin
        $dumpfile("part1.vcd");
        $dumpvars(0,testbench);
    end
    initial begin
        #200000;
        `uvm_fatal("WATCHDOG","Simulation exceeded 200 us")
    end
    initial forever begin
        @(matmul_test_pkg::check_c);
        for (int bank=0; bank<2; bank++) begin
            for (int row=0; row<8; row++) begin
                logic [31:0] result_word;
                result_word = bank == 0 ? u_matmul.matrix_C.ram[row] : u_matmul.matrix_C_1.ram[row];
                for (int col=0; col<4; col++) begin
                    if (result_word[col*8 +: 8] !== 8'h60)
                        `uvm_error("MATRIX_C",$sformatf("bank=%0d row=%0d lane=%0d got=%h expected=60",
                            bank,row,col,result_word[col*8 +: 8]))
                end
            end
        end
    end
endmodule
