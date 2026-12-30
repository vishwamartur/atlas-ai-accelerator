TOPLEVEL_LANG := verilog
SIM := verilator
TOPLEVEL := atlas_pe
MODULE := test_atlas_pe
SIM_BUILD = sim_build/$(TOPLEVEL)
VERILOG_SOURCES := $(abspath ../rtl/compute/atlas_pe.sv)
export PYTHONPATH := $(abspath .):$(PYTHONPATH)
COMPILE_ARGS += --timing -Wall -Wno-fatal

.PHONY: test test_pe test_m1 test_m2 test_m3 test_m4 test_m5 test_m6 test_m6_subsystem test_m7a test_m7b test_m8a test_m8b test_m8c test_m8d test_m8e test_m9
test: test_pe test_m1 test_m2 test_m3 test_m4 test_m5 test_m6 test_m6_subsystem test_m7a test_m7b test_m8a test_m8b test_m8c test_m8d test_m8e test_m9

test_pe:
	$(MAKE) sim TOPLEVEL=atlas_pe MODULE=test_atlas_pe VERILOG_SOURCES=$(abspath ../rtl/compute/atlas_pe.sv)

test_m1:
	$(MAKE) sim TOPLEVEL=atlas_m1_tile MODULE=test_atlas_m1_tile VERILOG_SOURCES=$(abspath ../rtl/compute/atlas_m1_tile.sv)

test_m2:
	$(MAKE) sim TOPLEVEL=atlas_m2_systolic4x4 MODULE=test_atlas_m2_systolic4x4 VERILOG_SOURCES=$(abspath ../rtl/compute/atlas_m2_systolic4x4.sv)

test_m3:
	$(MAKE) sim TOPLEVEL=atlas_m3_matmul4x4 MODULE=test_atlas_m3_matmul4x4 VERILOG_SOURCES="$(abspath ../rtl/compute/atlas_m2_systolic4x4.sv) $(abspath ../rtl/compute/atlas_m3_matmul4x4.sv)"

test_m4:
	$(MAKE) sim TOPLEVEL=atlas_m4_systolic4x4 MODULE=test_atlas_m4_systolic4x4 VERILOG_SOURCES=$(abspath ../rtl/compute/atlas_m4_systolic4x4.sv)

test_m5:
	$(MAKE) sim TOPLEVEL=atlas_m5_scratchpad MODULE=test_atlas_m5_scratchpad VERILOG_SOURCES=$(abspath ../rtl/memory/atlas_m5_scratchpad.sv)

test_m6:
	$(MAKE) sim TOPLEVEL=atlas_m6_dma_copy MODULE=test_atlas_m6_dma_copy VERILOG_SOURCES=$(abspath ../rtl/memory/atlas_m6_dma_copy.sv)

include $(shell cocotb-config --makefiles)/Makefile.sim

test_m6_subsystem:
	$(MAKE) sim TOPLEVEL=atlas_m6_dma_subsystem MODULE=test_atlas_m6_dma_subsystem VERILOG_SOURCES="$(abspath ../rtl/memory/atlas_m5_scratchpad.sv) $(abspath ../rtl/memory/atlas_m6_dma_copy.sv) $(abspath ../rtl/memory/atlas_m6_dma_subsystem.sv)"

test_m7a:
	$(MAKE) sim TOPLEVEL=atlas_m7a_bf16_mac MODULE=test_atlas_m7a_bf16_mac VERILOG_SOURCES=$(abspath ../rtl/compute/atlas_m7a_bf16_mac.sv)

test_m7b:
	$(MAKE) sim TOPLEVEL=atlas_m7b_fp16_mac MODULE=test_atlas_m7b_fp16_mac VERILOG_SOURCES=$(abspath ../rtl/compute/atlas_m7b_fp16_mac.sv)

test_m8a:
	$(MAKE) sim TOPLEVEL=atlas_m8_execution_controller MODULE=test_atlas_m8_execution_controller VERILOG_SOURCES=$(abspath ../rtl/control/atlas_m8_execution_controller.sv)

test_m8b:
	$(MAKE) sim TOPLEVEL=atlas_m8b_matmul4x4 MODULE=test_atlas_m8b_matmul4x4 VERILOG_SOURCES="$(abspath ../rtl/compute/atlas_m4_systolic4x4.sv) $(abspath ../rtl/compute/atlas_m8b_matmul4x4.sv)"

test_m8c:
	$(MAKE) sim TOPLEVEL=atlas_m8c_scratchpad3 MODULE=test_atlas_m8c_scratchpad3 VERILOG_SOURCES=$(abspath ../rtl/memory/atlas_m8c_scratchpad3.sv)

test_m8d:
	$(MAKE) sim TOPLEVEL=atlas_m8d_matmul_subsystem MODULE=test_atlas_m8d_matmul_subsystem VERILOG_SOURCES="$(abspath ../rtl/memory/atlas_m8c_scratchpad3.sv) $(abspath ../rtl/memory/atlas_m6_dma_copy.sv) $(abspath ../rtl/memory/atlas_m8e_result_writeback.sv) $(abspath ../rtl/compute/atlas_m4_systolic4x4.sv) $(abspath ../rtl/compute/atlas_m8b_matmul4x4.sv) $(abspath ../rtl/compute/atlas_m8d_matmul_subsystem.sv)"

test_m8e:
	$(MAKE) sim TOPLEVEL=atlas_m8e_result_writeback MODULE=test_atlas_m8e_result_writeback VERILOG_SOURCES=$(abspath ../rtl/memory/atlas_m8e_result_writeback.sv)

test_m9:
	$(MAKE) sim TOPLEVEL=atlas_m9_control_regs MODULE=test_atlas_m9_control_regs VERILOG_SOURCES=$(abspath ../rtl/control/atlas_m9_control_regs.sv)
