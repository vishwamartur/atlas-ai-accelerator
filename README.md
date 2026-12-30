# ATLAS — Open-source AI Training Accelerator

ATLAS (Advanced Training Logic and Accelerator System) is an experimental, training-first AI accelerator architecture. The project starts with a small, verifiable integer MAC processing element and grows toward tiled matrix compute, mixed-precision arithmetic, FPGA prototyping, and eventual ASIC exploration.

> Status: M0–M7b compute, memory and mixed-precision regressions are CI-verified. M8a execution control and M8b buffered INT8 matrix execution have been added; their current CI runs are pending. No FPGA hardware measurements or performance claims are established.

## Quick start

Requirements: Python 3.10+, Verilator 5.x, GNU Make, and a C++ compiler.

```bash
python -m pip install -r verification/requirements.txt
make -C verification
make lint
```

The Cocotb tests check directed corner cases and deterministic randomized vectors against Python reference calculations.

## Project layout

- rtl/compute/: compute RTL and buffered matrix execution
- rtl/memory/: scratchpad and DMA RTL
- rtl/control/: execution control RTL
- verification/: Cocotb tests and Python reference
- docs/: architecture and interface specifications
- scripts/: lint and test entry points
- .github/workflows/: CI

## Milestones

- M0: signed INT8 MAC processing element; CI-verified.
- M1: 4×4 parallel outer-product accumulation tile; CI-verified.
- M2: 4×4 nearest-neighbour systolic array with external wavefront skew; CI-verified.
- M3: automatic row-major 4×4 matrix input scheduler around M2; CI-verified.
- M4: runtime-K 4×4 systolic core; CI-verified.
- M5: dual-client 32-bit scratchpad with byte writes, registered responses and round-robin arbitration; CI-verified.
- M6: single-channel scratchpad block-copy DMA plus integrated M5 scratchpad subsystem (host client + DMA client); CI-verified.
- M7a: BF16 × BF16 multiply with FP32 accumulation; constrained finite-normal/signed-zero subset; CI-verified.
- M7b: FP16 × FP16 multiply with FP32 accumulation; constrained finite-input implementation; CI-verified.
- M8a: DMA-to-compute execution controller; sequences one DMA copy then one external compute operation; CI-verified when its workflow completes.
- M8b: buffered 4×4 INT8 matrix path with automatic wavefront feeder and M4 integration; CI validation pending.
- M9: scratchpad-connected matrix execution, software-visible command interface and larger K/tile scaling.
- M10: Intel FPGA synthesis and resource analysis.
- M11: ASIC flow exploration.

## Compute architecture

M0 implements a one-cycle registered signed INT8 multiply-accumulate operation:
result = acc_in + signed(a) * signed(b)

M1 computes a 4×4 output matrix over four accepted K beats using a parallel outer-product accumulation tile. M2 implements registered eastward A forwarding and southward B forwarding across a 4×4 PE grid. M3 accepts ordinary row-major 4×4 matrices and generates the canonical wavefront schedule. M4 generalizes the systolic stream core to a runtime K length from 1 to 65535; the caller supplies correctly skewed streams and exactly K matching products per PE.

M8a sequences a DMA endpoint and a compute endpoint. M8b buffers two 4×4 signed INT8 matrices, generates the required wavefront skew, feeds M4, and collects all sixteen completion pulses. M8b currently uses local operand registers rather than M5 scratchpad; K is limited to 1–4. The next integration step is a scratchpad-backed operand loader and a software-visible command interface.

See docs/specifications/atlas-m1.md through atlas-m6.md, atlas-m6-subsystem.md, atlas-m8a.md, and atlas-m8b.md for detailed contracts and limitations.

## Validation boundaries

GitHub Actions simulation and RTL lint are the current verification baseline. No FPGA board is currently part of the test setup; no synthesis resource, clock-frequency, throughput, power, or silicon performance claims are made.

## Licensing

Hardware RTL is proposed under CERN-OHL-S-2.0. Software and verification are proposed under Apache-2.0. Documentation is proposed under CC-BY-4.0. See LICENSE for the project-level notice. Add the complete upstream licence texts before a public release that relies on those licences.


### M8d — Scratchpad-backed matrix execution
- Integrates M8c three-client scratchpad, M6 DMA copy engine, M8b buffered 4x4 INT8 matrix engine, and a compute-side loader.
- Host stores A and B as four consecutive 32-bit words each, four row-major INT8 elements per word.
- Compute loader reads eight words through scratchpad client 2, unpacks bytes into M8b buffers, and launches matrix multiplication for K=1..4.
- Results and the completion mask are exposed on output ports; this revision does not write results back to memory.
- Integrated Cocotb regression checks scratchpad-to-matrix execution for K=1..4. CI validation is in progress.
