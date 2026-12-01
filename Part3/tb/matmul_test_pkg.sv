
`timescale 1ns/1ps
package matmul_test_pkg;
    import uvm_pkg::*;
    import apb_master_pkg::*;
    import mem_slave_pkg::*;
    `include "uvm_macros.svh"

    // =====================================================
    // APB MASTER SEQUENCE
    // =====================================================

    class matmul_apb_seq extends uvm_sequence #(apb_master_seq_item);
        `uvm_object_utils(matmul_apb_seq)

        function new(string name="matmul_apb_seq");
            super.new(name);
        endfunction

        task transfer(bit wr, bit [9:0] addr, inout logic [15:0] data);
            apb_master_seq_item tr;

            tr = apb_master_seq_item::type_id::create("tr");

            if ($test$plusargs("OBJECT_TRACE"))
                `uvm_info("OBJECT_TRACE",
                    $sformatf("Created %s (%s), instance ID %0d",
                    tr.get_name(), tr.get_type_name(),
                    tr.get_inst_id()), UVM_LOW)

            start_item(tr);

            tr.apb_tr = wr ? apb_master_seq_item::WRITE
                           : apb_master_seq_item::READ;
            tr.addr = addr;
            tr.data = data;
            tr.delay = 1;

            if ($test$plusargs("PRINT_OBJECT"))
                tr.print();

            finish_item(tr);

            data = tr.data;

            `uvm_info("APB_SEQ",
                $sformatf("%s addr=0x%03h data=0x%04h",
                wr ? "WRITE" : "READ", addr, data), UVM_LOW)
        endtask

        task write_reg(bit [9:0] addr, logic [15:0] data);
            transfer(1, addr, data);
        endtask

        task read_check(bit [9:0] addr, logic [15:0] expected);
            logic [15:0] data = 0;

            transfer(0, addr, data);

            if (data !== expected)
                `uvm_error("READBACK",
                    $sformatf("addr=%h got=%h expected=%h",
                    addr, data, expected))
        endtask

        task body();
            logic [15:0] status;
            bit completed;

            // Configure matrix base addresses.
            write_reg(10'h002, 0);
            write_reg(10'h004, 0);
            write_reg(10'h006, 0);

            // Configure matrix strides.
            write_reg(10'h008, 1);
            write_reg(10'h00a, 1);
            write_reg(10'h00c, 1);

            // Verify configuration registers.
            read_check(10'h002, 0);
            read_check(10'h004, 0);
            read_check(10'h006, 0);
            read_check(10'h008, 1);
            read_check(10'h00a, 1);
            read_check(10'h00c, 1);
            read_check(10'h00e, 0);

            // Start matrix multiplication.
            write_reg(10'h000, 1);
            read_check(10'h000, 1);

            // Poll DONE register.
            completed = 0;

            for (int polls=0; polls<200; polls++) begin
                status = 0;
                transfer(0, 10'h00e, status);

                if (status === 16'h0001) begin
                    completed = 1;

                    `uvm_info("DONE",
                        $sformatf("DONE observed after %0d polls",
                        polls+1), UVM_LOW)

                    break;
                end
            end

            if (!completed)
                `uvm_fatal("DONE_TIMEOUT",
                    "DONE was not observed in 200 polls")

            // No FP8 exceptions expected for binary inputs.
            read_check(10'h010, 0);

            // Keep START high while matrix C is checked.
        endtask
    endclass


    // =====================================================
    // FOUR-AGENT UVM ENVIRONMENT
    // =====================================================

    class matmul_env extends uvm_env;
        `uvm_component_utils(matmul_env)

        apb_master_agent master_agent;
        mem_slave_agent a_agent;
        mem_slave_agent b_agent;
        mem_slave_agent c_agent;

        function new(string name, uvm_component parent);
            super.new(name,parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);

            master_agent =
                apb_master_agent::type_id::create(
                    "master_agent",this);

            a_agent =
                mem_slave_agent::type_id::create(
                    "a_agent",this);

            b_agent =
                mem_slave_agent::type_id::create(
                    "b_agent",this);

            c_agent =
                mem_slave_agent::type_id::create(
                    "c_agent",this);
        endfunction
    endclass


    // =====================================================
    // RANDOMIZED SELF-CHECKING MATRIX MULTIPLICATION TEST
    // =====================================================

    class matmul_test extends uvm_test;
        `uvm_component_utils(matmul_test)

        matmul_env env;
        apb_master_config cfg;
        virtual apb_if vif;

        int checked_count;

        function new(string name, uvm_component parent);
            super.new(name,parent);
        endfunction


        // =================================================
        // Configure APB and memory agents.
        // =================================================

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);

            cfg = apb_master_config::type_id::create("cfg");

            uvm_config_db#(apb_master_config)::set(
                this,
                "env.master_agent*",
                "apb_master_config",
                cfg
            );

            if (!uvm_config_db#(virtual apb_if)::get(
                this,"","apb_vif",vif))
                `uvm_fatal("NO_VIF","Missing APB interface")

            // Matrix A: READ slave.
            uvm_config_db#(mem_mode_t)::set(
                this,"env.a_agent*","mem_mode",MEM_READ
            );

            // Matrix B: READ slave.
            uvm_config_db#(mem_mode_t)::set(
                this,"env.b_agent*","mem_mode",MEM_READ
            );

            // Matrix C: WRITE slave.
            uvm_config_db#(mem_mode_t)::set(
                this,"env.c_agent*","mem_mode",MEM_WRITE
            );

            env = matmul_env::type_id::create("env",this);
        endfunction


        // =================================================
        // Optional UVM debugging information.
        // =================================================

        function void end_of_elaboration_phase(uvm_phase phase);
            super.end_of_elaboration_phase(phase);

            if ($test$plusargs("TOPOLOGY"))
                uvm_top.print_topology();

            if ($test$plusargs("PRINT_COMPONENT"))
                env.print();

            if ($test$plusargs("DUMP_CONFIG"))
                uvm_config_db#(int)::dump();
        endfunction


        // =================================================
        // Convert exact integer results to FP8 E3M4.
        // Binary inputs produce dot products from 0 to 8.
        // =================================================

        function logic [7:0] int_to_fp8(int value);
            case (value)
                0: return 8'h00;
                1: return 8'h30;
                2: return 8'h40;
                3: return 8'h48;
                4: return 8'h50;
                5: return 8'h54;
                6: return 8'h58;
                7: return 8'h5C;
                8: return 8'h60;

                default: begin
                    `uvm_error("FP8_CONVERSION",
                        $sformatf("Unexpected integer value: %0d",
                        value))
                    return 8'hFF;
                end
            endcase
        endfunction


        // =================================================
        // Main verification procedure.
        // =================================================

        task run_phase(uvm_phase phase);

            matmul_apb_seq seq;
            mem_slave_sequence a_seq, b_seq, c_seq;

            // Randomized input matrices.
            bit matrix_a [0:7][0:7];
            bit matrix_b [0:7][0:7];

            // Independently calculated reference matrix.
            int expected_c [0:7][0:7];

            // Packed memory words.
            logic [31:0] word_a;
            logic [31:0] word_b;
            logic [31:0] result_word;

            logic [7:0] expected_fp8;

            phase.raise_objection(this);

            checked_count = 0;

            seq = matmul_apb_seq::type_id::create("seq");

            a_seq =
                mem_slave_sequence::type_id::create("a_seq");

            b_seq =
                mem_slave_sequence::type_id::create("b_seq");

            c_seq =
                mem_slave_sequence::type_id::create("c_seq");


            // =============================================
            // STEP 1: Randomize matrices A and B.
            // =============================================

            for (int i=0; i<8; i++) begin
                for (int j=0; j<8; j++) begin

                    matrix_a[i][j] = $urandom_range(1,0);
                    matrix_b[i][j] = $urandom_range(1,0);

                end
            end

            `uvm_info("RANDOM_MATRIX",
                "Generated randomized 8x8 matrices A and B",
                UVM_LOW)


            // =============================================
            // STEP 2: Calculate expected matrix C.
            //
            // C[i][j] = SUM(A[i][k] * B[k][j])
            //
            // This reference calculation is independent
            // of the DUT.
            // =============================================

            for (int i=0; i<8; i++) begin
                for (int j=0; j<8; j++) begin

                    expected_c[i][j] = 0;

                    for (int k=0; k<8; k++) begin

                        expected_c[i][j] +=
                            int'(matrix_a[i][k]) *
                            int'(matrix_b[k][j]);

                    end
                end
            end

            `uvm_info("REFERENCE_MODEL",
                "Calculated all 64 expected matrix C values",
                UVM_LOW)


            // =============================================
            // STEP 3: Initialize external memory models.
            // =============================================

            for (int bank=0; bank<2; bank++) begin

                for (int addr=0; addr<1024; addr++) begin

                    env.a_agent.m_driver.write_mem(
                        bank,addr,32'h00000000);

                    env.b_agent.m_driver.write_mem(
                        bank,addr,32'h00000000);

                    // Sentinel detects missing DUT writes.
                    env.c_agent.m_driver.write_mem(
                        bank,addr,32'hFFFFFFFF);

                end


                // =========================================
                // STEP 4: Pack randomized FP8 inputs.
                //
                // A: bank selects row group.
                // B: bank selects column group.
                //
                // Four FP8 values per 32-bit memory word.
                // =========================================

                for (int addr=0; addr<8; addr++) begin

                    word_a = 0;
                    word_b = 0;

                    for (int lane=0; lane<4; lane++) begin

                        word_a[lane*8 +: 8] =
                            matrix_a[bank*4+lane][addr]
                            ? 8'h30 : 8'h00;

                        word_b[lane*8 +: 8] =
                            matrix_b[addr][bank*4+lane]
                            ? 8'h30 : 8'h00;

                    end

                    env.a_agent.m_driver.write_mem(
                        bank,addr,word_a);

                    env.b_agent.m_driver.write_mem(
                        bank,addr,word_b);

                end
            end

            `uvm_info("MEM_INIT",
                "External A and B memories initialized",
                UVM_LOW)


            // =============================================
            // STEP 5: Start infinite memory sequences.
            //
            // join_none allows the finite APB sequence
            // to execute concurrently with the slaves.
            // =============================================

            fork

                a_seq.start(env.a_agent.m_sequencer);

                b_seq.start(env.b_agent.m_sequencer);

                c_seq.start(env.c_agent.m_sequencer);

            join_none


            // =============================================
            // STEP 6: Wait for reset and run APB sequence.
            // =============================================

            wait(vif.PRESET_N === 1'b1);

            repeat(3) @(negedge vif.PCLK);

            seq.start(env.master_agent.m_sequencer);

            @(negedge vif.PCLK);


            // =============================================
            // STEP 7: Retrieve and verify matrix C.
            //
            // C bank: row group.
            // C address: column.
            // C byte lane: row within group.
            // =============================================

            for (int bank=0; bank<2; bank++) begin

                for (int addr=0; addr<8; addr++) begin

                    result_word =
                        env.c_agent.m_driver.read_mem(
                            bank,addr);

                    for (int lane=0; lane<4; lane++) begin

                        expected_fp8 = int_to_fp8(
                            expected_c[bank*4+lane][addr]);

                        if (result_word[lane*8 +: 8]
                            !== expected_fp8) begin

                            `uvm_error("MATRIX_C",
                                $sformatf(
                                "C[%0d][%0d] FAIL: got=%h expected=%h",
                                bank*4+lane,
                                addr,
                                result_word[lane*8 +: 8],
                                expected_fp8))

                        end
                        else begin

                            checked_count++;

                            `uvm_info("MATRIX_C",
                                $sformatf(
                                "C[%0d][%0d] PASS: got=%h expected=%h",
                                bank*4+lane,
                                addr,
                                result_word[lane*8 +: 8],
                                expected_fp8),
                                UVM_LOW)

                        end
                    end
                end
            end


            // =============================================
            // STEP 8: Report verification summary.
            // =============================================

            `uvm_info("CHECK_SUMMARY",
                $sformatf("%0d/64 matrix values matched",
                checked_count), UVM_NONE)

            if (checked_count != 64)
                `uvm_error("CHECK_SUMMARY",
                    "Not all 64 matrix values matched")

            `uvm_info("TEST_DONE",
                "Completed randomized matrix verification",
                UVM_LOW)

            // Dropping the objection ends the run phase,
            // including the infinite memory sequences.
            phase.drop_objection(this);

        endtask


        // =================================================
        // Final test result.
        // =================================================

        function void report_phase(uvm_phase phase);

            uvm_report_server server;

            super.report_phase(phase);

            server = uvm_report_server::get_server();

            if (checked_count == 64 &&
                server.get_severity_count(UVM_ERROR) == 0 &&
                server.get_severity_count(UVM_FATAL) == 0) begin

                `uvm_info("RESULT",
                    "PART3 RANDOMIZED PASS: 64 FP8 C values checked",
                    UVM_NONE)

            end
            else begin

                `uvm_info("RESULT",
                    "PART3 RANDOMIZED FAIL: inspect UVM errors",
                    UVM_NONE)

            end

        endfunction

    endclass

endpackage