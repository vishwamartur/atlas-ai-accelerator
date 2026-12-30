#!/usr/bin/env bash
set -euo pipefail
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_pe rtl/compute/atlas_pe.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m1_tile rtl/compute/atlas_m1_tile.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m2_systolic4x4 rtl/compute/atlas_m2_systolic4x4.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m3_matmul4x4 rtl/compute/atlas_m2_systolic4x4.sv rtl/compute/atlas_m3_matmul4x4.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m4_systolic4x4 rtl/compute/atlas_m4_systolic4x4.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m5_scratchpad rtl/memory/atlas_m5_scratchpad.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m6_dma_copy rtl/memory/atlas_m6_dma_copy.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m6_dma_subsystem rtl/memory/atlas_m5_scratchpad.sv rtl/memory/atlas_m6_dma_copy.sv rtl/memory/atlas_m6_dma_subsystem.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m7a_bf16_mac rtl/compute/atlas_m7a_bf16_mac.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m7b_fp16_mac rtl/compute/atlas_m7b_fp16_mac.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m8_execution_controller rtl/control/atlas_m8_execution_controller.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m8b_matmul4x4 rtl/compute/atlas_m4_systolic4x4.sv rtl/compute/atlas_m8b_matmul4x4.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m8c_scratchpad3 rtl/memory/atlas_m8c_scratchpad3.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m8d_matmul_subsystem rtl/memory/atlas_m8c_scratchpad3.sv rtl/memory/atlas_m6_dma_copy.sv rtl/memory/atlas_m8e_result_writeback.sv rtl/compute/atlas_m4_systolic4x4.sv rtl/compute/atlas_m8b_matmul4x4.sv rtl/compute/atlas_m8d_matmul_subsystem.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m8e_result_writeback rtl/memory/atlas_m8e_result_writeback.sv
verilator --lint-only --timing -Wall -Wno-fatal --top-module atlas_m9_control_regs rtl/control/atlas_m9_control_regs.sv
