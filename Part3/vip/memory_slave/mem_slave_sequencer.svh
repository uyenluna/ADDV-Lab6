`ifndef MEM_SLAVE_SEQUENCER_SVH
`define MEM_SLAVE_SEQUENCER_SVH

class mem_slave_sequencer extends
    uvm_sequencer #(mem_slave_seq_item);

    `uvm_component_utils(mem_slave_sequencer)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

endclass

`endif