# M8c — Three-client scratchpad

## Purpose
Adds a compute/operand-loader requester alongside the existing host and DMA requesters without changing the M5 two-client contract. This is the shared-memory primitive for the next scratchpad-backed matrix path.

## Interface and protocol
- Three independent requesters, each with req, write, word address, 32-bit write data and four byte enables.
- ready is a combinational grant; the selected request is accepted on the rising edge.
- Every accepted read or write produces a one-cycle registered response-valid pulse for the granted client.
- Read data is registered alongside response-valid. Write response data is unspecified.
- Losing clients must hold request and payload stable until granted.
- Addresses are 32-bit word indices; storage depth must equal 2**ADDR_WIDTH.
- Memory is not reset. Control and response state is reset synchronously active-low.

## Arbitration
Work-conserving rotating priority across host (client 0), DMA (client 1), and compute (client 2). The next priority advances to the client after each grant. Under continuous contention, each client is granted once per three accepted transactions; idle requesters do not consume slots.

## Boundaries
This module is a new primitive and is not yet wired into the M6 DMA subsystem or M8b matrix engine. The next integration stage will expose the third port to a scratchpad operand loader. No synthesis, FPGA timing, resource, or performance claims are made.

## Verification
Cocotb checks reset, writes/reads, byte enables, one-cycle response pulses, and three-way round-robin service under continuous contention.
