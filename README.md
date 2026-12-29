# ATLAS — Open-source AI Training Accelerator

ATLAS (Advanced Training Logic and Accelerator System) is an experimental, training-first AI accelerator architecture. The project starts with a small, verifiable integer MAC processing element and will grow toward tiled matrix compute, mixed-precision arithmetic, FPGA prototyping, and eventual ASIC exploration.

> Status: M0–M2 RTL and simulation regressions are implemented. M3 is newly added and awaiting CI verification. No FPGA hardware measurements or performance claims are established.

## M0: Processing element

`rtl/compute/atlas_pe.sv` implements a one-cycle registered signed INT8 multiply-accumulate operation:

`result = acc_in + signed(a) * signed(b)`

When `valid_in` is high at a rising edge, `result` captures the operation and `valid_out` is asserted for the following cycle. When `valid_in` is low, `valid_out` is cleared. `result` holds its previous value. Active-low synchronous reset clears both outputs.

The PE is intentionally a simple fixed-latency block. A ready/valid backpressure protocol is deferred to the array integration milestone.

## Quick start

Requirements: Python 3.10+, Verilator 5.x, GNU Make, and a C++ compiler.

```bash
python -m pip install -r verification/requirements.txt
make -C verification
make lint
```

The Cocotb testbench checks directed corner cases and deterministic randomized vectors against a Python integer reference model.

## Project layout

- `rtl/compute/`: synthesizable compute RTL
- `verification/`: Cocotb tests and Python reference
- `docs/`: architecture and interface specifications
- `scripts/`: lint and test entry points
- `.github/workflows/`: CI

## Roadmap

- M0: signed INT8 MAC PE (implemented and CI-verified)
- M1: 4x4 parallel outer-product accumulation tile (implemented and CI-verified)
- M2: 4x4 nearest-neighbour systolic array and wavefront validity (implemented and CI-verified)
- M3: automatic 4x4 input wavefront scheduler (RTL and Cocotb regression added; CI validation pending)
- M4: scratchpad and memory arbitration
- M5: command scheduler and DMA
- M6: BF16/FP16 multiply with FP32 accumulation
- M7: Intel FPGA synthesis and resource analysis
- M8: training-oriented software kernels and multi-tile scaling
- M9: ASIC flow exploration

## Licensing

Hardware RTL is proposed under CERN-OHL-S-2.0. Software and verification are proposed under Apache-2.0. Documentation is proposed under CC-BY-4.0. See `LICENSE` for the project-level notice. Add the complete upstream licence texts before a public release that relies on those licences.


## M1 compute tile

M1 adds a 4x4 INT8 outer-product accumulation tile in
`rtl/compute/atlas_m1_tile.sv`. Four accepted K beats produce a packed
4x4 matrix of signed INT32 results. See
`docs/specifications/atlas-m1.md` for the cycle contract and limitations.


## M2 systolic array

`rtl/compute/atlas_m2_systolic4x4.sv` adds registered eastward A forwarding and southward B forwarding across a 4x4 PE grid. The input streams use the canonical wavefront skew described in `docs/specifications/atlas-m2.md`; each output has an independent completion bit in `c_valid`. M2 lint and simulation regression pass in GitHub Actions. No FPGA synthesis or hardware measurements have been performed.


## M3 matrix interface

`rtl/compute/atlas_m3_matmul4x4.sv` wraps M2 with a simple row-major 4x4 matrix interface. It captures A and B on `start`, generates the canonical wavefront schedule, exposes per-cell `c_valid`, and asserts `done` after the final PE completes. See `docs/specifications/atlas-m3.md`. This is a fixed-K=4, single-operation wrapper; it has no queue, DMA, or scratchpad.
