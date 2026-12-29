# M6 — Scratchpad DMA copy engine

## Purpose
M6 adds a single-channel word-copy DMA master for the M5 scratchpad request/response port. It copies a contiguous range of 32-bit words from source to destination using one outstanding operation at a time.

## Programming interface
- Pulse `start` while `busy=0).
- `src_addr`, `dst_addr`: word addresses, not byte addresses.
- `word_count`: number of 32-bit words; zero completes immediately.
- `busy`: high while a non-empty transfer is active.
- `done`: one-cycle pulse after the final destination write response.
- `error`: reserved for illegal internal FSM state; no address-range checking is implemented.

## Memory master protocol
The DMA connects to one M5 client port.
- In READ_REQ it asserts `mem_req=1`, `mem_write=0`; in WRITE_REQ it asserts `mem_req=1`, `mem_write=1`.
- A request is accepted at a rising edge when `mem_ready=1).
- The DMA waits for `mem_rsp_valid) before proceeding.
- Read response data is captured and then written to the destination.
- Writes use all four byte lanes.
- Exactly one operation is outstanding; no bursts or pipelining.
- Source and destination increment by one word after each completed copy.
- Overlapping source/destination ranges are not guaranteed to have memmove semantics.

## Reset and limitations
Active-low synchronous reset. No descriptor queue, interrupts, scatter/gather, byte count, partial-word transfer, timeout, or bus error response. The DMA assumes every accepted request eventually receives a response. Address overflow wraps at ADDR_WIDTH.

## Verification
Cocotb tests use a deterministic memory responder and cover zero-length completion, multiword copies, request stalls, response sequencing, and destination contents. This simulation does not establish FPGA timing or throughput.
