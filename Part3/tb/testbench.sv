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
    mem_if mem_a(clk, resetn);
    mem_if mem_b(clk, resetn);
    mem_if mem_c(clk, resetn);
    matmul_apb_external_mem u_matmul (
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
        .bram_addr_a(mem_a.addr_0),
        .bram_rdata_a(mem_a.rdata_0),
        .a_mem_access_0(mem_a.en_0),
        .bram_addr_a_1(mem_a.addr_1),
        .bram_rdata_a_1(mem_a.rdata_1),
        .a_mem_access_1(mem_a.en_1),
        .bram_addr_b(mem_b.addr_0),
        .bram_rdata_b(mem_b.rdata_0),
        .b_mem_access_0(mem_b.en_0),
        .bram_addr_b_1(mem_b.addr_1),
        .bram_rdata_b_1(mem_b.rdata_1),
        .b_mem_access_1(mem_b.en_1),
        .bram_addr_c(mem_c.addr_0),
        .bram_wdata_c(mem_c.wdata_0),
        .c_data_available(mem_c.en_0),
        .bram_addr_c_1(mem_c.addr_1),
        .bram_wdata_c_1(mem_c.wdata_1),
        .c_data_available_1(mem_c.en_1)
    );
    initial begin
        repeat(4) @(negedge clk);
        resetn = 1;
        pe_resetn = 1;
    end
    initial begin
        uvm_config_db#(virtual apb_if)::set(null,"uvm_test_top*","apb_vif",apb);
        uvm_config_db#(virtual mem_if)::set(null,"uvm_test_top.env.a_agent*","mem_vif",mem_a);
        uvm_config_db#(virtual mem_if)::set(null,"uvm_test_top.env.b_agent*","mem_vif",mem_b);
        uvm_config_db#(virtual mem_if)::set(null,"uvm_test_top.env.c_agent*","mem_vif",mem_c);
        run_test("matmul_test");
    end
    initial begin
        $dumpfile("part3.vcd");
        $dumpvars(0,testbench);
    end
    initial begin
        #200000;
        `uvm_fatal("WATCHDOG","Simulation exceeded 200 us")
    end
        // Part 3: Controlled assertion error injection
    initial begin

        // Top-level assertion failure
        if ($test$plusargs("INJECT_TOP")) begin
            wait(resetn && pe_resetn);
            wait(u_matmul.done === 1'b1);

            // Allow DONE to be sampled high.
            @(posedge clk);
            @(negedge clk);

            $display("[INJECT_TOP] Forcing DONE low at %0t", $time);

            force u_matmul.done = 1'b0;

            repeat (2) @(negedge clk);

            release u_matmul.done;

            $display("[INJECT_TOP] Released DONE at %0t", $time);
        end

        // Processing element assertion failure
        if ($test$plusargs("INJECT_PE")) begin
            wait(resetn && pe_resetn);
            wait(u_matmul.start_mat_mul === 1'b1);

            repeat (3) @(negedge clk);

            $display("[INJECT_PE] Corrupting PE00 output A at %0t", $time);

            force u_matmul.u_matmul_8x8.u_top_left.u_systolic_pe_matrix.pe00.out_a = 8'hFF;

            repeat (2) @(negedge clk);

            release u_matmul.u_matmul_8x8.u_top_left.u_systolic_pe_matrix.pe00.out_a;

            $display("[INJECT_PE] Released PE00 output A at %0t", $time);
        end
    end
endmodule
