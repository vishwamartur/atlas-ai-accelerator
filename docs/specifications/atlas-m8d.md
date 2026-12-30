# M8d — Scratchpad-backed matrix execution subsystem

## Purpose
Integrates the three-client M8c scratchpad, M6 DMA copy engine, M8b buffered 4x4 INT8 matrix engine, and a compute-side operand loader.

## Memory map and data format
The host initializes two 4x4 signed INT8 matrices in scratchpad. Each matrix occupies four consecutive 32-bit words in row-major byte order. The lowest-address word contains elements 0..3 in byte lanes 0..3; subsequent words contain elements 4..7, 8..11 and 12..15. The compute command supplies A and B base word addresses. The loader reads four words from each base and serially writes their bytes into the M8b operand buffers.

## Interfaces
- Host read/write port is scratchpad client 0.
- DMA copy engine is scratchpad client 1.
- Operand loader is read-only scratchpad client 2.
- DMA accepts the M6 contiguous-copy command interface.
- Compute command supplies A base, B base and K (1..4).
- Result matrix and valid mask are exposed from M8b.

## Sequencing
A compute command latches its descriptor, reads eight words from scratchpad, unpacks 32 bytes into the matrix buffers, then starts M8b and waits for its completion. The scratchpad's single-port arbiter arbitrates host, DMA and loader traffic. Host/DMA may continue to request memory while compute loads operands.

## Limits
One compute command at a time. Matrices are fixed at 4x4; K is 1..4. This revision reads all 16 bytes of each matrix regardless of K. There is no software register bus, interrupt, result writeback, queue, timeout, abort, or multi-command scheduling. Result data is available on the output port and is not written to scratchpad. DMA and compute are independent command channels and should not be launched in a way that overwrites active matrix inputs. No FPGA synthesis or hardware performance claim is made.
