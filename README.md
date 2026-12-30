# ATLAS — Open-source AI Training Accelerator

ATLAS (Advanced Training Logic and Accelerator System) is an experimental, training-first AI accelerator architecture. It is being developed as an open-source hardware and verification project, starting with a small signed integer MAC and progressing toward tiled matrix compute, scratchpad memory, DMA, mixed-precision arithmetic, and eventually FPGA prototyping and ASIC-flow exploration.

> **Current status:** Milestones M0–M8e have passed their RTL lint/Cocotb workflows, including the M8d integrated matrix compute and result-writeback path. M9 adds a standalone software-visible control/status register block; its CI verification is pending. This is simulation evidence only; no FPGA synthesis, hardware measurements, or performance claims have been established.

## Quick start

### Requirements

- Python 3.10+
- Verilator 5.x
- GNU Make
- A C++ compiler

### Install and run

```bash
python -m pip install -r verification/requirements.txt
make -C verification
make lint
```

The aggregate verification target runs the milestone regressions through M9. Individual milestone targets are also available:

```bash
make -C verification test_m8d
make -C verification test_m8e
make -C verification test_m9
```

The Cocotb tests include directed cases and deterministic randomized vectors checked against Python reference calculations. GitHub Actions runs RTL lint and simulation regressions; see the repository's Actions page for the latest run status.

## Project layout

- `rtl/compute/` — processing elements, systolic compute, and matrix execution
- `rtl/memory/` — scratchpads and DMA
- `rtl/control/` — execution sequencing and software-visible registers
- `verification/` — Cocotb tests and Python reference models
- `docs/specifications/` — milestone architecture and interface contracts
- `scripts/` — lint and test entry points
- `.github/workflows/` — continuous integration

## Milestones

| Milestone | Implementation | Status |
|---|---|---|
| M0 | Signed INT8 multiply-accumulate processing element | CI-verified |
| M1 | 4×4 parallel outer-product accumulation tile | CI-verified |
| M2 | 4×4 nearest-neighbour systolic array with external wavefront skew | CI-verified |
| M3 | Automatic row-major 4×4 matrix input scheduler around M2 | CI-verified |
| M4 | Runtime-K 4×4 systolic core (K = 1…65,535) | CI-verified |
| M5 | Dual-client 32-bit scratchpad with byte writes and round-robin arbitration | CI-verified |
| M6 | Single-channel block-copy DMA and integrated host/DMA scratchpad subsystem | CI-verified |
| M7a | BF16 × BF16 multiply with FP32 accumulation; constrained numerical subset | CI-verified |
| M7b | FP16 × FP16 multiply with FP32 accumulation; constrained numerical subset | CI-verified |
| M8a | DMA-to-compute execution controller | CI-verified |
| M8b | Buffered 4×4 INT8 matrix engine with automatic wavefront feeder | CI-verified |
| M8c | Three-client scratchpad for host, DMA, and compute access | CI-verified |
| M8d | Scratchpad-backed 4×4 INT8 matrix execution with result writeback and host readback | CI-verified |
| M8e | 16-word INT32 matrix result writeback engine, integrated into M8d | CI-verified |
| M9 | Software-visible command/status register block | CI pending |

### M8d integrated data path

M8d connects the M8c three-client scratchpad, M6 DMA copy engine, and M8b buffered matrix engine:

1. The host writes matrix A and matrix B into scratchpad memory.
2. Each 4×4 INT8 matrix is stored as four consecutive 32-bit words, with four row-major INT8 elements packed into each word.
3. The compute-side loader reads the eight operand words through scratchpad client 2 and unpacks the bytes into the M8b operand buffers.
4. M8b generates the wavefront schedule and runs the M4 systolic core.
5. After successful computation, the integrated M8e writer stores all 16 INT32 result words at the supplied result base address.
6. `compute_done` pulses only after all write responses are received; the host can read back the result words through client 0.

The integrated path supports K = 1…4 and one matrix operation at a time. DMA and compute commands are independent interfaces and must not be used in ways that overwrite operands or result storage during an active operation.

### M9 software control

M9 provides a 32-bit single-outstanding register interface for programming A, B, and result base word addresses plus K, then launching M8d with a write-one-to-trigger START bit. STATUS reports BUSY, sticky DONE, and sticky ERROR. See `docs/specifications/atlas-m9.md` for the register map and bus timing. M9 is currently a standalone control block; a combined M9+M8d SoC wrapper and CPU/bus integration are not yet implemented.

## Compute architecture notes

- M0 performs a registered signed INT8 operation: `result = acc_in + signed(a) * signed(b)`.
- M1 is a parallel outer-product tile; it is not a nearest-neighbour systolic array.
- M2 forwards A eastward and B southward through registered PE links. Its caller supplies the wavefront skew.
- M3 accepts row-major matrices and generates the canonical wavefront schedule.
- M4 is a streaming systolic core. Runtime K does not remove the caller's responsibility to provide correctly skewed streams and exactly K matching products per PE.
- M8b stores its operands in local registers; M8d is the milestone that loads operands from the shared scratchpad.

## Numerical and validation boundaries

The M7a BF16 and M7b FP16 arithmetic blocks intentionally implement constrained finite-input subsets, not complete IEEE-754 behavior. Their specifications document unsupported subnormal, infinity, and NaN cases and other numerical limitations. Do not treat these experimental blocks as production floating-point units.

The current verification baseline is Verilator lint plus Cocotb simulation. The project has no FPGA board in its current test setup. No synthesis resource counts, clock frequency, throughput, power, silicon area, or measured hardware performance are claimed.

## Next engineering steps

- Verify M9 in CI and integrate its register interface with the M8d subsystem.
- Add DMA descriptor/control registers and a unified software command sequence.
- Expand matrix dimensions and K beyond the current 4×4, K≤4 integrated path.
- Strengthen floating-point verification, including exponent boundaries and special-value behavior.
- Add FPGA synthesis constraints and resource/timing reports once a supported target board/device is selected.
- Explore an ASIC implementation flow after the architecture and verification contracts mature.

## Specifications

See `docs/specifications/` for the detailed interface contracts and limitations, including:

- `atlas-m1.md` through `atlas-m6.md`
- `atlas-m6-subsystem.md`
- `atlas-m7a.md` and `atlas-m7b.md`
- `atlas-m8a.md` through `atlas-m8e.md`
- `atlas-m9.md`

## Licensing

Hardware RTL is proposed under CERN-OHL-S-2.0. Software and verification are proposed under Apache-2.0. Documentation is proposed under CC-BY-4.0. See `LICENSE` for the project-level notice. Add the complete upstream licence texts before a public release that relies on those licences.
