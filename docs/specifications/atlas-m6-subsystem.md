# M6 integrated DMA subsystem

## Purpose
`atlas_m6_dma_subsystem` connects the M6 single-channel block-copy engine to client 1 of the M5 dual-client scratchpad. The host-facing port is client 0. This creates an executable shared-memory path for later command scheduling and compute integration.

## Interfaces
- Host port: single-word request, write flag, word address, 32-bit write data and four byte enables; grant/ready and registered response-valid/read-data.
- DMA command: start, source word address, destination word address and 16-bit word count.
- DMA status: busy, one-cycle done pulse and error.
- Internal memory: M5 scratchpad with round-robin arbitration.

## Operation
1. Initialize source words through the host port.
2. Pulse `dma_start` with source, destination and count.
3. DMA accesses scratchpad client 1; host accesses client 0.
4. M5 arbitrates simultaneous requests and returns registered response-valid pulses.
5. DMA reads and writes one word at a time until the transfer completes.
6. Read destination words through the host port.

Addresses are word addresses, not byte addresses. DMA writes enable all four byte lanes.

## Limitations
- One DMA command and one outstanding memory operation; no descriptors, bursts or scatter/gather.
- Single-port scratchpad; arbitration can pause either client.
- No timeout, ECC, memory protection or external memory controller.
- Overlapping ranges are not guaranteed to have `memmove` semantics.
- Zero-length commands complete immediately.
- Verification is RTL simulation and lint only. No FPGA synthesis, board validation or performance claim is made.
