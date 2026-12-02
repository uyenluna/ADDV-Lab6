SHELL := /bin/bash
.DEFAULT_GOAL := run
VCS ?= vcs
FLAGS := -full64 -sverilog -ntb_opts uvm-1.2 -timescale=1ns/1ps -debug_access+all -kdb
INC := +incdir+vip/common +incdir+vip/master +incdir+vip/memory_slave
RTL := rtl/fp8_mult.sv rtl/fp8_add.sv rtl/fp8_mac.sv rtl/matmul.v rtl/matmul_8x8.v rtl/apb_slave_8x8.sv rtl/matmul_apb_external_mem.sv
TB := vip/common/apb_if.sv vip/common/apb_common_pkg.sv vip/master/apb_master_pkg.sv vip/memory_slave/mem_if.sv vip/memory_slave/mem_slave_pkg.sv tb/matmul_test_pkg.sv tb/testbench.sv
ARGS ?=
.PHONY: compile run debug clean
compile:
	$(VCS) $(FLAGS) $(INC) $(RTL) $(TB) tb/matmul_assertions.sv -top testbench -o simv -l compile.log
run: compile
	./simv $(ARGS) -l run.log
# Each debug feature gets a separate run/log for the report.
debug: compile
	./simv +TOPOLOGY -l topology.log
	./simv +UVM_CONFIG_DB_TRACE +DUMP_CONFIG -l config.log
	./simv +PRINT_COMPONENT -l component.log
	./simv +PRINT_OBJECT -l object.log
	./simv +UVM_OBJECTION_TRACE -l objection.log
	./simv +UVM_PHASE_TRACE -l phase.log
	./simv +UVM_VERBOSITY=UVM_HIGH -l verbosity.log
	./simv +OBJECT_TRACE -l object_trace.log
clean:
	rm -rf simv simv.daidir csrc *.vcd *.log ucli.key DVEfiles

# Open-source simulation tools
VERILATOR ?= verilator
SURFER ?= surfer
GTKWAVE ?= gtkwave

UVM_HOME ?= $(HOME)/ADDV-labs/UVM
UVM_PKG ?= $(UVM_HOME)/uvm_pkg_all_v2020_3_1_nodpi.svh

.PHONY: verilator surfer gtkwave

verilator:
	$(VERILATOR) -Wno-fatal -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC \
		--assert --coverage --sv -j 4 \
		+incdir+$(UVM_HOME) +define+UVM_NO_DPI \
		$(INC) $(UVM_PKG) $(RTL) $(TB) \
		tb/matmul_assertions.sv \
		--top-module testbench --binary --trace \
		--Mdir obj_dir
	set -o pipefail; ./obj_dir/Vtestbench $(ARGS) | tee verilator.log

surfer:
	$(SURFER) part3.vcd

gtkwave:
	$(GTKWAVE) part3.vcd