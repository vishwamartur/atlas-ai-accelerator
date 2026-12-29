TOPLEVEL_LANG := verilog
SIM := verilator
TOPLEVEL := atlas_pe
MODULE := test_atlas_pe
SIM_BUILD = sim_build/$(TOPLEVEL)
VERILOG_SOURCES := $(abspath ../rtl/compute/atlas_pe.sv)
export PYTHONPATH := $(abspath .):$(PYTHONPATH)
COMPILE_ARGS += --timing -Wall -Wno-fatal

.PHONY: test test_pe test_m1
test: test_pe test_m1

test_pe:
	$(MAKE) sim TOPLEVEL=atlas_pe MODULE=test_atlas_pe VERILOG_SOURCES=$(abspath ../rtl/compute/atlas_pe.sv)

test_m1:
	$(MAKE) sim TOPLEVEL=atlas_m1_tile MODULE=test_atlas_m1_tile VERILOG_SOURCES=$(abspath ../rtl/compute/atlas_m1_tile.sv)

include $(shell cocotb-config --makefiles)/Makefile.sim
