# M8e — INT32 matrix result writeback engine

## Purpose
M8e transfers a completed 4×4 INT32 result matrix from a 512-bit input snapshot to a word-addressed memory port.

## Interface and transaction contract
- `start` captures `base_addr` and all 512 result bits while idle.
- The engine issues 16 sequential full-word writes at `base_addr + 0` through `base_addr + 15`.
- Word `i` is `result_matrix[32*i +: 32]`; byte enable is always `4'b1111`.
- `mem_req` remains asserted in REQUEST until `mem_ready` accepts the request.
- After acceptance, the engine waits for `mem_rsp_valid` before advancing to the next word.
- `done` is a one-cycle pulse after the sixteenth response. `busy` is high outside IDLE.
- A start pulse while busy is ignored. Reset aborts an in-flight transfer.

## Integration
The memory interface matches the request/ready/response shape of an M8c scratchpad client. Connect it to a dedicated scratchpad client, or arbitrate it with another client if sharing a port. The module is intentionally standalone and does not yet alter M8d's existing client-2 operand-loader wiring.

## Limits
There is one outstanding write at a time. There is no burst support, queue, timeout, retry, bus error input, or address-range checking. Addresses are word addresses and wrap at the configured address width. The source matrix is snapshotted at command acceptance, so the producer may change its output after `start`.
