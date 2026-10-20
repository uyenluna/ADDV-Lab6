VCS = vcs -full64 -sverilog -debug_access+all -kdb

mult:
	$(VCS) fp8_mult.sv fp8_mult_tb.sv

run_mult:
	./simv

add:
	$(VCS) fp8_add.sv fp8_add_tb.sv

run_add:
	./simv

clean:
	rm -rf simv simv.daidir csrc *.fsdb ucli.key novas_dump.log