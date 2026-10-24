VCS = vcs -full64 -sverilog -debug_access+all -kdb

apb_8x8:
	$(VCS) fp8_mult.sv fp8_add.sv fp8_mac.sv matmul.v matmul_8x8.v matmul_with_ram_8x8.v apb_slave_8x8.sv matmul_with_ram_apb_8x8.sv matmul_with_ram_apb_8x8_tb.sv

run:
	./simv

clean:
	rm -rf simv simv.daidir csrc *.fsdb ucli.key novas_dump.log
