`ifndef MEM_SLAVE_DRIVER_SVH
`define MEM_SLAVE_DRIVER_SVH

class mem_slave_driver extends
    uvm_driver #(mem_slave_seq_item);

    `uvm_component_utils(mem_slave_driver)

    virtual mem_if vif;
    mem_mode_t mode;

    // External memory model: two banks
    logic [31:0] mem_0 [0:1023];
    logic [31:0] mem_1 [0:1023];

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual mem_if)::get(
            this, "", "mem_vif", vif))
            `uvm_fatal("MEM_DRIVER", "Memory interface not found")

        if (!uvm_config_db#(mem_mode_t)::get(
            this, "", "mem_mode", mode))
            `uvm_fatal("MEM_DRIVER", "Memory mode not configured")
    endfunction

    // Allow the test to initialize memory
    function void write_mem(
        int bank,
        int addr,
        logic [31:0] data
    );
        if (bank == 0)
            mem_0[addr] = data;
        else
            mem_1[addr] = data;
    endfunction

    // Allow the test to retrieve memory contents
    function logic [31:0] read_mem(
        int bank,
        int addr
    );
        if (bank == 0)
            return mem_0[addr];
        else
            return mem_1[addr];
    endfunction

    virtual task run_phase(uvm_phase phase);

        mem_slave_seq_item req;

        if (mode == MEM_READ) begin
            vif.rdata_0 <= 0;
            vif.rdata_1 <= 0;
        end

        forever begin

            seq_item_port.get_next_item(req);

            @(posedge vif.clk);

            req.mode = mode;
            req.en_0 = vif.en_0;
            req.en_1 = vif.en_1;
            req.addr_0 = vif.addr_0;
            req.addr_1 = vif.addr_1;

            if (vif.resetn) begin

                if (mode == MEM_READ) begin

                    if (vif.en_0) begin
                        req.data_0 = mem_0[vif.addr_0];
                        vif.rdata_0 <= req.data_0;
                    end

                    if (vif.en_1) begin
                        req.data_1 = mem_1[vif.addr_1];
                        vif.rdata_1 <= req.data_1;
                    end

                end else if (mode == MEM_WRITE) begin

                    if (vif.en_0) begin
                        req.data_0 = vif.wdata_0;
                        mem_0[vif.addr_0] = req.data_0;
                    end

                    if (vif.en_1) begin
                        req.data_1 = vif.wdata_1;
                        mem_1[vif.addr_1] = req.data_1;
                    end

                end
            end

            seq_item_port.item_done();

        end
    endtask

endclass

`endif