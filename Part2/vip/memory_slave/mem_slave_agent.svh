`ifndef MEM_SLAVE_AGENT_SVH
`define MEM_SLAVE_AGENT_SVH

class mem_slave_agent extends uvm_agent;

    `uvm_component_utils(mem_slave_agent)

    mem_slave_driver m_driver;
    mem_slave_sequencer m_sequencer;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        m_driver = mem_slave_driver::type_id::create(
            "m_driver", this);

        m_sequencer = mem_slave_sequencer::type_id::create(
            "m_sequencer", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        m_driver.seq_item_port.connect(
            m_sequencer.seq_item_export);
    endfunction

endclass

`endif