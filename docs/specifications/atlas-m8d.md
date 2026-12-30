# M8d — Scratchpad-backed matrix execution with result writeback

## Purpose
Integrates the three-client M8c scratchpad, M6 DMA copy engine, M8b buffered 4x4 INT8 matrix engine, operand loader, and M8e result writer.

## Memory map and data format
The host initializes two 4x4 signed INT8 matrices in scratchpad. Each matrix occupies four consecutive 32-bit words in row-major byte order. The lowest-address word contains elements 0..3 in byte lanes 0..3; subsequent words contain elements 4..7, 8..11 and 12..15. The compute command supplies A and B base word addresses. The loader reads four words from each base and serially writes their bytes into the M8b operand buffers.

On successful compute completion, the result writer stores sixteen consecutive signed INT32 result words at `result_base_addr`. Result element `C[i]` is stored at word address `result_base_addr + i`; byte lanes contain the ordinary little-endian 32-bit representation. The host can read the words through client 0.

## Interfaces
- Host read/write port is scratchpad client 0.
- DMA copy engine is scratchpad client 1.
- Operand loader and result writer share scratchpad client 2; the arbiter serializes their requests.
- DMA accepts the M6 contiguous-copy command interface.
- Compute command supplies A base, B base, result base and K (1..4).
- Result matrix and valid mask remain exposed from M8b.
- `compute_done` pulses only after all sixteen result writes have received responses. Invalid K and matrix errors complete with `compute_error` and do not start writeback.

## Sequencing
A compute command latches its descriptor, reads eight operand words from scratchpad, unpacks 32 bytes into the matrix buffers, starts M8b, and waits for matrix completion. On success, M8e snapshots the result matrix and writes sixteen words through client 2. The compute command completes after the final write response. The host and DMA can contend for scratchpad access; the three-client arbiter grants one transaction per cycle.

## Limits
One compute command at a time. Matrices are fixed at 4x4; K is 1..4. This revision reads all 16 bytes of each matrix regardless of K. There is no software register bus, interrupt, queue, timeout, abort, or multi-command scheduling. DMA and compute are independent command channels and should not be launched in a way that overwrites active matrix inputs or result storage. Result address range and overlap are not checked. No FPGA synthesis or hardware performance claim is made.
