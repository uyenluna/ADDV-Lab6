VCS = vcs -full64 -sverilog -debug_access+all -kdb

mult:
	$(VCS) fp8_mult.sv fp8_mult_tb.sv

run_mult:
	./simv

add:
	$(VCS) fp8_add.sv fp8_add_tb.sv

run_add:
	./simv

mac:
	$(VCS) fp8_mult.sv fp8_add.sv fp8_mac.sv fp8_mac_tb.sv

run_mac:
	./simv

matmul:
	$(VCS) fp8_mult.sv fp8_add.sv fp8_mac.sv matmul.v matmul_with_ram.v matmul_with_ram_tb.v

matmul_exception:
	$(VCS) fp8_mult.sv fp8_add.sv fp8_mac.sv matmul.v matmul_with_ram.v matmul_exception_tb.v

run_matmul:
	./simv

clean:
	rm -rf simv simv.daidir csrc *.fsdb ucli.key novas_dump.log