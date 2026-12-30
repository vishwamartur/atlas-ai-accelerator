# M8a — DMA-to-compute execution controller

## Purpose

M8a adds a small command sequencer above the existing M6 DMA and M4
runtime-K systolic core. A command performs exactly one scratchpad block copy,
waits for DMA completion, pulses the compute start interface, and waits for
the external compute completion signal.

This is a control-plane milestone. It does not yet fetch matrix operands from
scratchpad, generate M4's wavefront-skewed A/B streams, collect C results, or
provide a software-visible register bus.

## Command interface

- `cmd_start`: one-cycle command acceptance in IDLE.
- `cmd_src_addr`, `cmd_dst_addr`: scratchpad word addresses for the DMA.
- `cmd_word_count`: number of 32-bit words to copy.
- `cmd_k_length`: runtime K length forwarded to the compute start interface.

Command fields are latched when `cmd_start` is accepted. A new command is
ignored while `busy` is high. The controller does not validate address
ranges or whether the copied region is large enough for the matrix operation.

## Sequencing

1. Pulse `dma_start` for one cycle with the latched copy descriptor.
2. Wait for `dma_done` or `dma_error`.
3. On successful DMA completion, pulse `compute_start` for one cycle and
   present the latched `compute_k_length`.
4. Wait for `compute_done` or `compute_error`.
5. Pulse `done` for one cycle and return to IDLE.

A DMA or compute error terminates the command, sets sticky `error`, and
pulses `done`. A subsequent accepted command clears `error`. Reset also
clears it. `busy` is high in every non-IDLE state.

## Integration contract and limitations

- DMA and compute engines are external handshake endpoints.
- The DMA endpoint is expected to accept the one-cycle start pulse and later
  assert completion or error. Its busy signal is exposed only as an observation
  input; the controller does not gate sequencing on it.
- M4 requires externally wavefront-skewed operand streams. M8a does not
  connect or generate those streams.
- `cmd_word_count=0` is passed through to M6; M6 reports immediate completion,
  after which M8a still launches compute.
- There is no timeout, abort, queue, descriptor chaining, overlap, interrupt,
  address validation, or recovery from a nonresponsive endpoint.
- No FPGA synthesis, resource, timing, or performance claim is made.

## Verification

The Cocotb test uses deterministic behavioral DMA and compute endpoints to
check descriptor latching, sequencing, pulse widths, completion, and both
error paths. It does not validate physical scratchpad timing or matrix
arithmetic; those are covered by their own milestone tests.
