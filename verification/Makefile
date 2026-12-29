TOPLEVEL_LANG := verilog
SIM := verilator
TOPLEVEL := atlas_pe
MODULE := test_atlas_pe
VERILOG_SOURCES := $(abspath ../rtl/compute/atlas_pe.sv)
export PYTHONPATH := $(abspath .):$(PYTHONPATH)
COMPILE_ARGS += --timing -Wall -Wno-fatal

include $(shell cocotb-config --makefiles)/Makefile.sim
