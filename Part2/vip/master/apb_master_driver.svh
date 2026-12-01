/*--------------------------------------------------------------
 *  File Name 	: apb_master_driver.svh
 *  Title 		: APB master driver class 	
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

class apb_master_driver extends uvm_driver#(apb_master_seq_item);
	`uvm_component_utils(apb_master_driver)
	
	virtual apb_if 			vif;
	apb_master_seq_item 	m_apb_master_seq_item;
		
	//--------------------------------------------------------------------
	//	Methods
	//--------------------------------------------------------------------	
	extern function new(string name = "apb_master_driver", uvm_component parent = null);
	extern virtual function void build_phase(uvm_phase phase);
	extern virtual task run_phase(uvm_phase phase);
	extern virtual task wait_for_reset();
	extern virtual task get_and_drive();
	extern virtual task init_signals();
endclass

// Function: new
// Definition: class constructor
function apb_master_driver::new(string name = "apb_master_driver", uvm_component parent = null);
	super.new(name, parent);
endfunction: new	
	
// Function: build_phase
// Definition: standard uvm_phase
function void apb_master_driver::build_phase(uvm_phase phase);
	super.build_phase(phase);
	if (!uvm_config_db#(virtual apb_if)::get(this, "", "apb_vif", vif)) begin
		`uvm_fatal(get_full_name(), "No virtual interface specified for apb_master_driver")
	end 
	
endfunction: build_phase	
	
// Task: run_phase
// Definition: standard uvm_phase	
task apb_master_driver::run_phase(uvm_phase phase);
	super.run_phase(phase);
			
	init_signals();
	wait_for_reset();
	get_and_drive();
	
endtask
	
// Task: get_and_drive
// Definition: this task select the transfer type
task apb_master_driver::get_and_drive();
    forever begin
        seq_item_port.get_next_item(m_apb_master_seq_item);
        repeat (m_apb_master_seq_item.delay + 1) @(negedge vif.PCLK);
        vif.PSEL <= 1;
        vif.PENABLE <= 0;
        vif.PADDR <= m_apb_master_seq_item.addr;
        vif.PWRITE <= (m_apb_master_seq_item.apb_tr == apb_master_seq_item::WRITE);
        vif.PWDATA <= m_apb_master_seq_item.data;
        @(negedge vif.PCLK);
        vif.PENABLE <= 1;
        // DUT accepts on posedge; sample before deasserting on negedge.
        begin
            bit accepted;
            accepted = 0;
            for (int cycles = 0; cycles < 100; cycles++) begin
                @(posedge vif.PCLK);
                if (vif.PREADY === 1'b1) begin
                    if (m_apb_master_seq_item.apb_tr == apb_master_seq_item::READ)
                        m_apb_master_seq_item.data = vif.PRDATA;
                    accepted = 1;
                    break;
                end
            end
            if (!accepted) `uvm_fatal("APB_TIMEOUT", "PREADY did not assert")
        end
        @(negedge vif.PCLK);
        vif.PSEL <= 0;
        vif.PENABLE <= 0;
        `uvm_info("APB_DRIVER", m_apb_master_seq_item.convert2string(), UVM_MEDIUM)
        seq_item_port.item_done();
    end
endtask

// Task: wait_for_reset
// Description: This class is used to wait reset signal.
task apb_master_driver::wait_for_reset ();
	wait(vif.PRESET_N === 1'b1);	
endtask

// Task: init_signals
// Description: This class is used give initial value to apb master signals.
task apb_master_driver::init_signals();
	vif.master.PSEL    	<= 1'b0;
	vif.master.PWRITE   <= 1'b0;
	vif.master.PENABLE  <= 1'b0;
endtask	



