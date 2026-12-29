# ATLAS-M3: automatic 4x4 input wavefront scheduler

## Interface

- Accepts two packed row-major 4x4 signed INT8 matrices (`a_matrix`, `b_matrix`).
- `start` captures both matrices when `busy` is low.
- `busy` remains high until the bottom-right PE completes.
- `done` pulses after the final output completion.
- `c_valid[15:0]` and `c_matrix` are the M2 per-cell completion and result interfaces.

## Scheduling

The wrapper injects A[i][k] at cycle k+i and B[k][j] at cycle k+j. It generates valid padding automatically, then stops injection while the systolic wavefront drains. A new request is rejected while busy; no queue or overlapping context is provided.

## Arithmetic and limits

Arithmetic is inherited from M2: signed INT8 products, signed INT32 accumulation, and two's-complement wraparound. This milestone supports one 4x4 matrix multiplication at a time, fixed K=4, no backpressure, and no DMA or scratchpad.

## Verification

Regression checks ordinary row-major matrix submission, busy/done timing, per-cell completion, and result equality against the Python integer reference model.