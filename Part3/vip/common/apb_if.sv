/*--------------------------------------------------------------
 *  File Name 	: apb_if.sv
 *  Title 		: APB interface
 *  Author		: sefaveske@gmail.com	
 *  Date		: 08/19/2018
 *
 *               ##     ####   #    #
 *              #  #   #       #    #
 *             #    #   ####   #    #
 *             ######       #  #    #
 *             #    #  #    #   #  #
 *             #    #   ####     ##
 * ------------------------------------------------------------*/
`ifndef _APB_IF_
`define _APB_IF_
	
`include "apb_defines.svh"
interface apb_if(input bit PCLK, PRESET_N);
	
	logic [`ADDR_WIDTH-1:0] PADDR;
	logic [`DATA_WIDTH-1:0] PWDATA;
	logic [`DATA_WIDTH-1:0] PRDATA;
	
	logic 		PSEL;
	logic 		PENABLE;
	logic 		PWRITE;
	logic 		PREADY;
	
	
	clocking master_cb @(posedge PCLK);
		output PADDR, PSEL, PENABLE, PWRITE, PWDATA;
		input  PRDATA, PREADY;
	endclocking: master_cb
	
	
	clocking slave_cb @(posedge PCLK);
		input  PADDR, PSEL, PENABLE, PWRITE, PWDATA;
		output PRDATA, PREADY;
	endclocking: slave_cb
	
	modport master(	input  PRDATA, PREADY,PRESET_N,
					output PADDR, PSEL, PENABLE, PWRITE, PWDATA	);
	
	modport slave(	input  PADDR, PSEL, PENABLE, PWRITE, PWDATA,PRESET_N,
					output PRDATA, PREADY);
	
	

    // Adapted for the Lab 3 active-low reset and posedge DUT.
    apb_known: assert property (@(posedge PCLK) disable iff (!PRESET_N)
        !$isunknown({PSEL, PENABLE}));
    apb_setup: assert property (@(posedge PCLK) disable iff (!PRESET_N)
        (PSEL && !PENABLE) |=> (PSEL && PENABLE &&
            $stable({PADDR, PWRITE, PWDATA})));
    apb_wait: assert property (@(posedge PCLK) disable iff (!PRESET_N)
        (PSEL && PENABLE && !PREADY) |=>
            (PSEL && PENABLE && $stable({PADDR, PWRITE, PWDATA})));
    apb_enable: assert property (@(posedge PCLK) disable iff (!PRESET_N)
        PENABLE |-> PSEL);
endinterface
`endif
