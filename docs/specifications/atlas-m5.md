# M5 — Dual-client scratchpad

## Purpose
A shared local-memory primitive for compute and data-movement clients. It has one physical read/write port and two requesters.

## Storage
- ADDR_WIDTH defaults to 8; DEPTH defaults to 2**ADDR_WIDTH.
- Addresses are word indices; each word is 32 bits.
- Memory contents are intentionally not reset, supporting common FPGA block-RAM inference patterns.
- DEPTH must equal 2**ADDR_WIDTH.

## Request protocol
Each client drives req, write, addr, wdata and byte_en. A request is accepted on a rising edge when ready is high.
- ready is a combinational grant.
- Byte-enable bit 0 selects bits 7:0.
- Reads return the addressed 32-bit word.
- Every accepted operation, including writes, receives a one-cycle registered response-valid pulse.
- Read data is registered with response-valid. Write response data is unspecified.
- A losing requester must hold its request and payload stable until granted.

## Arbitration
If only one client requests, it is granted. If both request, a round-robin preference bit selects the winner; after granting one client, the other is preferred next. This prevents starvation under continuous simultaneous requests.

## Limitations
No queues, bursts, independent read/write ports, ECC, parity, error response, or byte addressing. Reset is active-low synchronous and clears control/response state, not memory. Verify block-RAM inference and timing in the target Quartus version.

## Verification
Cocotb coverage includes reset, read/write, byte enables, simultaneous requests, round-robin fairness, and response timing. Simulation does not establish FPGA resource inference or timing.
