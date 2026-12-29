# ATLAS architecture overview — v0.1

## Goals
ATLAS is a research architecture for large-model training acceleration. The design emphasizes tiled matrix compute, explicit local data reuse, mixed-precision arithmetic, and a software-visible command interface.

## Non-goals for M0
M0 is not an AI accelerator or a complete training datapath. It is a single arithmetic building block. It does not implement floating-point arithmetic, memory, scheduling, DMA, RISC-V, PCIe, DDR, HBM, attention, optimizer updates, or a full training loop.

## Evolution
1. Processing element (M0): signed INT8 MAC, 32-bit accumulator input/output.
2. Systolic array (M1/M2): wavefront matrix multiplication.
3. Local memory and data movement (M3/M4).
4. Mixed precision (M5): BF16/FP16 products with FP32 accumulation, subject to numerical specification.
5. FPGA and ASIC evaluation (M6+).

## Initial array concept
The first array target is 4x4 for functional validation, then parameterizable 8x8 and 16x16. The earlier 16x16 figure is an architectural aspiration, not a validated FPGA resource target.

## Design principles
- Explicit bit widths and signedness.
- Deterministic reset and valid timing.
- Independent reference models.
- No performance claims without measured reports.
- Keep interfaces stable and versioned.
