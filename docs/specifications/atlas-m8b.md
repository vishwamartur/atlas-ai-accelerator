# M8b — Buffered 4×4 matrix execution path

## Purpose

M8b integrates a small row-major operand buffer, automatic wavefront skew
generation, and the existing M4 runtime-K systolic core. It is the first
standalone end-to-end matrix operation interface in ATLAS.

## Loading operands

The host writes signed INT8 elements through:
- `load_en`: write enable, accepted only while idle and when `start` is low.
- `load_bank`: 0 selects A, 1 selects B.
- `load_addr[3:0]`: row-major index 0–15.
- `load_data[7:0]`: signed INT8 element.

A is a 4×4 row-major matrix. B is a 4×4 row-major matrix. Only the first
K columns of A and first K rows of B are used for an operation.

## Starting and completion

A one-cycle `start` while idle latches `k_length`. Supported values are
1 through 4. The module pulses the M4 core start, emits the canonical
wavefront-skewed streams, and waits until all sixteen M4 completion bits
have been observed. `done` is a one-cycle pulse. `busy` is high from
accepted valid start through result completion. `error` is sticky until
the next accepted command or reset. Invalid K (zero or greater than four)
produces an immediate done pulse and sets error.

The result bus is the M4 row-major array of sixteen signed INT32 values.
Each `c_valid` bit is the M4 one-cycle completion pulse for that output;
the bus holds each output after completion.

## Data schedule

For row i, A[i][k] is presented at cycle k+i. For column j, B[k][j] is
presented at cycle k+j. The M4 nearest-neighbour links align both streams
at PE(i,j) after i+j registered hops. The feeder runs through K+5 inclusive
to deliver the final product to PE(3,3).

## Limitations

- K is limited to 1–4 because the local operand buffers each hold 4×4 values.
- The buffers are internal registers, not the M5 scratchpad.
- No DMA, scratchpad read port, software register bus, multi-command queue,
  backpressure, or simultaneous load/compute is implemented.
- The host must load all required operand elements before starting.
- INT8 multiplication and INT32 accumulation use M4's modulo-2^32 behavior.
- No FPGA synthesis, timing, area, power, or performance claim is made.

## Verification

The Cocotb regression loads matrices over the host write interface, runs
multiple K values, and compares all sixteen outputs against an independent
integer matrix multiplication reference. It also checks invalid K handling.
