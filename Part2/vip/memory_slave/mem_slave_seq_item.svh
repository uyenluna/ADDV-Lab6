`ifndef MEM_SLAVE_SEQ_ITEM_SVH
`define MEM_SLAVE_SEQ_ITEM_SVH

class mem_slave_seq_item extends uvm_sequence_item;

    mem_mode_t mode;

    bit en_0;
    bit en_1;

    bit [9:0] addr_0;
    bit [9:0] addr_1;

    logic [31:0] data_0;
    logic [31:0] data_1;

    `uvm_object_utils_begin(mem_slave_seq_item)
        `uvm_field_enum(mem_mode_t, mode, UVM_ALL_ON)
        `uvm_field_int(en_0, UVM_ALL_ON)
        `uvm_field_int(en_1, UVM_ALL_ON)
        `uvm_field_int(addr_0, UVM_ALL_ON)
        `uvm_field_int(addr_1, UVM_ALL_ON)
        `uvm_field_int(data_0, UVM_ALL_ON)
        `uvm_field_int(data_1, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "mem_slave_seq_item");
        super.new(name);
    endfunction

endclass

`endif