`timescale 1ns/1ps
package matmul_test_pkg;
    import uvm_pkg::*;
    import apb_master_pkg::*;
    `include "uvm_macros.svh"

    event check_c;

    class matmul_apb_seq extends uvm_sequence #(apb_master_seq_item);
        `uvm_object_utils(matmul_apb_seq)
        function new(string name="matmul_apb_seq"); super.new(name); endfunction

        task transfer(bit wr, bit [9:0] addr, inout logic [15:0] data);
            apb_master_seq_item tr;
            tr = apb_master_seq_item::type_id::create("tr");
            if ($test$plusargs("OBJECT_TRACE"))
                `uvm_info("OBJECT_TRACE", $sformatf("Created %s (%s), instance ID %0d",
                    tr.get_name(), tr.get_type_name(), tr.get_inst_id()), UVM_LOW)
            start_item(tr);
            tr.apb_tr = wr ? apb_master_seq_item::WRITE : apb_master_seq_item::READ;
            tr.addr = addr;
            tr.data = data;
            tr.delay = 1;
            if ($test$plusargs("PRINT_OBJECT")) tr.print();
            finish_item(tr);
            data = tr.data;
            `uvm_info("APB_SEQ", $sformatf("%s addr=0x%03h data=0x%04h",
                wr ? "WRITE" : "READ", addr, data), UVM_LOW)
        endtask

        task write_reg(bit [9:0] addr, logic [15:0] data);
            transfer(1, addr, data);
        endtask
        task read_check(bit [9:0] addr, logic [15:0] expected);
            logic [15:0] data = 0;
            transfer(0, addr, data);
            if (data !== expected)
                `uvm_error("READBACK", $sformatf("addr=%h got=%h expected=%h",addr,data,expected))
        endtask

        task body();
            logic [15:0] status;
            bit completed;
            // Lab 3 map uses TWO-BYTE offsets, not the VIP's original four-byte offsets.
            write_reg(10'h002, 0); // A base
            write_reg(10'h004, 0); // B base
            write_reg(10'h006, 0); // C base
            write_reg(10'h008, 1); // A stride
            write_reg(10'h00a, 1); // B stride
            write_reg(10'h00c, 1); // C stride
            read_check(10'h002, 0);
            read_check(10'h004, 0);
            read_check(10'h006, 0);
            read_check(10'h008, 1);
            read_check(10'h00a, 1);
            read_check(10'h00c, 1);
            read_check(10'h00e, 0);
            write_reg(10'h000, 1);
            read_check(10'h000, 1);
            completed = 0;
            for (int polls=0; polls<200; polls++) begin
                status = 0;
                transfer(0, 10'h00e, status);
                if (status === 16'h0001) begin
                    completed = 1;
                    `uvm_info("DONE", $sformatf("DONE observed after %0d polls",polls+1), UVM_LOW)
                    break;
                end
            end
            if (!completed) `uvm_fatal("DONE_TIMEOUT", "DONE was not observed in 200 polls")
            read_check(10'h010, 0); // No FP8 exceptions for ones x ones.
            // Keep START high while the testbench checks C, matching Lab 3.
        endtask
    endclass

    class matmul_env extends uvm_env;
        `uvm_component_utils(matmul_env)
        apb_master_agent master_agent;
        function new(string name, uvm_component parent); super.new(name,parent); endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            master_agent = apb_master_agent::type_id::create("master_agent",this);
        endfunction
    endclass

    class matmul_test extends uvm_test;
        `uvm_component_utils(matmul_test)
        matmul_env env;
        apb_master_config cfg;
        virtual apb_if vif;
        function new(string name, uvm_component parent); super.new(name,parent); endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            cfg = apb_master_config::type_id::create("cfg");
            uvm_config_db#(apb_master_config)::set(this,"env.master_agent*","apb_master_config",cfg);
            if (!uvm_config_db#(virtual apb_if)::get(this,"","apb_vif",vif))
                `uvm_fatal("NO_VIF","Missing APB interface")
            env = matmul_env::type_id::create("env",this);
        endfunction
        function void end_of_elaboration_phase(uvm_phase phase);
            super.end_of_elaboration_phase(phase);
            if ($test$plusargs("TOPOLOGY")) uvm_top.print_topology();
            if ($test$plusargs("PRINT_COMPONENT")) env.print();
            if ($test$plusargs("DUMP_CONFIG")) uvm_config_db#(int)::dump();
        endfunction
        task run_phase(uvm_phase phase);
            matmul_apb_seq seq;
            phase.raise_objection(this,"Run APB configuration/start/poll sequence");
            seq = matmul_apb_seq::type_id::create("seq");
            wait(vif.PRESET_N === 1'b1);
            repeat(3) @(negedge vif.PCLK);
            seq.start(env.master_agent.m_sequencer);
            // Check C in the module, retaining the Lab 3 RAM checking mechanism.
            // The module reacts to this event and completes the check in zero time.
            -> check_c;
            @(negedge vif.PCLK);
            phase.drop_objection(this,"Finished APB sequence and matrix check");
        endtask
        function void report_phase(uvm_phase phase);
            uvm_report_server server;
            super.report_phase(phase);
            server = uvm_report_server::get_server();
            if (server.get_severity_count(UVM_ERROR)==0 && server.get_severity_count(UVM_FATAL)==0)
                `uvm_info("RESULT","PART1 PASS: APB sequence and 64 FP8 C values checked",UVM_NONE)
            else `uvm_info("RESULT","PART1 FAIL: inspect UVM errors",UVM_NONE)
        endfunction
    endclass
endpackage
