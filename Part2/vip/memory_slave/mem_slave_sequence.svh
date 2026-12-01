`ifndef MEM_SLAVE_SEQUENCE_SVH
`define MEM_SLAVE_SEQUENCE_SVH

class mem_slave_sequence extends
    uvm_sequence #(mem_slave_seq_item);

    `uvm_object_utils(mem_slave_sequence)

    function new(string name = "mem_slave_sequence");
        super.new(name);
    endfunction

    virtual task body();
        mem_slave_seq_item req;

        forever begin
            req = mem_slave_seq_item::type_id::create("req");
            start_item(req);
            finish_item(req);
        end
    endtask

endclass

`endif