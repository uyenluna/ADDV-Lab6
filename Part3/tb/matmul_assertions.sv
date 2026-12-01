`timescale 1ns/1ps
`include "uvm_macros.svh"

// Four checks for the complete matrix multiplier.
module matmul_top_assertions (
    input logic clk, resetn, pe_resetn,
    input logic [3:0] state,
    input logic start, start_mat_mul, done,
    input logic valid0, valid1,
    input logic [9:0] addr0, addr1,
    input logic [31:0] data0, data1
);
    import uvm_pkg::*;

    // An accepted START must launch the multiplier two clocks later.
    a_start_launch: assert property (
        @(posedge clk) disable iff (!resetn || !pe_resetn)
        (state == 4'd0 && start) |-> ##2 start_mat_mul
    ) else `uvm_error("TOP_START", "START did not launch the multiplier")

    // A launched operation must complete within a bounded time.
    a_launch_done: assert property (
        @(posedge clk) disable iff (!resetn || !pe_resetn)
        $rose(start_mat_mul) |-> ##[1:45] done
    ) else `uvm_error("TOP_DONE", "Multiplier did not complete in time")

    // DONE stays asserted while software keeps START asserted.
    a_done_hold: assert property (
        @(posedge clk) disable iff (!resetn)
        (done && start) |=> done
    ) else `uvm_error("TOP_DONE_HOLD", "DONE cleared before START was cleared")

    // Each C write needs an active operation and known address/data.
    a_c_write: assert property (
        @(posedge clk) disable iff (!resetn || !pe_resetn)
        (valid0 || valid1) |->
        (start_mat_mul &&
         (!valid0 || !$isunknown({addr0, data0})) &&
         (!valid1 || !$isunknown({addr1, data1})))
    ) else `uvm_error("TOP_C_WRITE", "Invalid matrix C write")
endmodule


// Four reusable checks for each processing element.
module pe_assertions (
    input logic clk, reset,
    input logic [7:0] in_a, in_b,
    input logic [7:0] out_a, out_b, out_c,
    input logic [4:0] flags,
    input logic [7:0] mac_next
);
    import uvm_pkg::*;

    // A is forwarded after one clock.
    a_forward_a: assert property (
        @(posedge clk) disable iff (reset)
        1'b1 |=> (out_a == $past(in_a))
    ) else `uvm_error("PE_A", $sformatf("%m: A forwarding failed"))

    // B is forwarded after one clock.
    a_forward_b: assert property (
        @(posedge clk) disable iff (reset)
        1'b1 |=> (out_b == $past(in_b))
    ) else `uvm_error("PE_B", $sformatf("%m: B forwarding failed"))

    // Synchronous reset clears forwarded data, accumulator, and flags.
    a_reset: assert property (
        @(posedge clk)
        reset |=> ({out_a, out_b, out_c, flags} == '0)
    ) else `uvm_error("PE_RESET", $sformatf("%m: Reset failed"))

    // The accumulator registers the previous cycle's FP8 adder result.
    a_accumulator: assert property (
        @(posedge clk) disable iff (reset)
        1'b1 |=> (out_c == $past(mac_next))
    ) else `uvm_error("PE_ACC", $sformatf("%m: Accumulator update failed"))
endmodule


// Attach the top-level checks without changing the RTL.
bind matmul_apb_external_mem matmul_top_assertions top_checks (
    .clk(PCLK),
    .resetn(PRESETn),
    .pe_resetn(pe_resetn),
    .state(state),
    .start(start),
    .start_mat_mul(start_mat_mul),
    .done(done),
    .valid0(c_data_available),
    .valid1(c_data_available_1),
    .addr0(bram_addr_c),
    .addr1(bram_addr_c_1),
    .data0(bram_wdata_c),
    .data1(bram_wdata_c_1)
);

// Attach the same PE checks to every processing_element instance.
bind processing_element pe_assertions pe_checks (
    .clk(clk),
    .reset(reset),
    .in_a(in_a),
    .in_b(in_b),
    .out_a(out_a),
    .out_b(out_b),
    .out_c(out_c),
    .flags(flags),
    .mac_next(u_mac.add_result)
);