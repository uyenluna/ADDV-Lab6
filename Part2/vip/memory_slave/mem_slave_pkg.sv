`ifndef MEM_SLAVE_PKG_SV
`define MEM_SLAVE_PKG_SV

package mem_slave_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    `include "mem_defines.svh"
    `include "mem_slave_seq_item.svh"
    `include "mem_slave_sequencer.svh"
    `include "mem_slave_sequence.svh"
    `include "mem_slave_driver.svh"
    `include "mem_slave_agent.svh"

endpackage

`endif