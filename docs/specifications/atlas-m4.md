# M4 — Runtime-K 4×4 systolic array

## Purpose

M4 generalizes the M2 4×4 nearest-neighbour INT8 systolic array from a fixed four-product reduction to a runtime-selected K length. It remains a streaming compute core; it does not buffer complete matrices or generate input skew.

## Interface

- start: synchronous operation boundary. Clears PE accumulators, counters, valid pipelines, and output-valid bits; captures k_length.
- k_length[15:0]: number of products per output, captured on start. Values 1–65535 are supported. Zero disables accumulation and produces no completion pulses.
- a_west[31:0], a_valid[3:0]: four signed INT8 row-stream inputs and per-row valid bits.
- b_north[31:0], b_valid[3:0]: four signed INT8 column-stream inputs and per-column valid bits.
- c_matrix[511:0]: sixteen row-major signed INT32 accumulations.
- c_valid[15:0]: one-cycle completion pulse per output, row-major bit mapping.

## Data schedule

The caller supplies the canonical wavefront skew: A[i][k] enters row i at cycle k+i; B[k][j] enters column j at cycle k+j. Each PE consumes a product only when both its A and B valid signals are asserted. Each PE independently counts accepted products and emits its result on the Kth matching pair. Input gaps are permitted; streams must preserve order and deliver exactly K matching pairs to every PE.

## Arithmetic and limitations

- Signed two's-complement INT8 operands.
- Signed INT32 accumulation with modulo-2^32 wraparound; no saturation.
- Registered eastward A and southward B forwarding.
- One operation at a time; start aborts/reinitializes any prior operation.
- No backpressure, matrix input buffer, automatic wavefront scheduler, DMA, scratchpad, or runtime tile dimensions.
- k_length is captured on start; changing it during an operation has no effect.

M4 is a functional RTL milestone. No FPGA synthesis, timing closure, or hardware performance measurements are claimed.
