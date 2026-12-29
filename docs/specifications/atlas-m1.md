# ATLAS-M1: 4x4 INT8 accumulation tile

## Scope

M1 adds a 4x4 parallel outer-product accumulation tile. It is a compute tile,
not yet a complete physically pipelined systolic array, DMA engine, or
transformer accelerator.

## Interface and operation

- A[i] is signed INT8 at `a_rows[i*8 +: 8]`.
- B[j] is signed INT8 at `b_cols[j*8 +: 8]`.
- Each accepted `valid_in` beat contributes A x B.
- Four accepted beats represent K=0,1,2,3 and form
  `C[i][j] = sum(k=0..3, A[k][i] * B[k][j])`.
- Assert `start` with `valid_in` on the first beat of each tile.
- Assert `valid_out` on the fourth accepted beat. Results are packed as
  signed INT32 at `c_matrix[(i*4+j)*32 +: 32]`.
- Input gaps are allowed. Do not assert `start` again until a new tile.
- Result matrix holds between completions.

## Arithmetic

Signed two's-complement INT8 operands, signed 16-bit products, sign-extended
INT32 accumulation, and two's-complement wraparound. No saturation.

## Limitations

No backpressure, DMA, configurable K, simultaneous tile contexts, or physical
nearest-neighbour systolic forwarding. Those are future milestones.
