`ifndef MEM_IF_SV
`define MEM_IF_SV

interface mem_if(input logic clk, input logic resetn);

    // Memory bank 0
    logic        en_0;
    logic [9:0]  addr_0;
    logic [31:0] rdata_0;
    logic [31:0] wdata_0;

    // Memory bank 1
    logic        en_1;
    logic [9:0]  addr_1;
    logic [31:0] rdata_1;
    logic [31:0] wdata_1;

endinterface

`endif