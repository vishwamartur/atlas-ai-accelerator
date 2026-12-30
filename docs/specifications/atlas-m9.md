# M9 — Software-visible command and status registers

## Purpose
M9 adds a small synchronous register interface for programming and launching the existing M8d 4×4 INT8 matrix subsystem. It is a control-plane block; it does not instantiate M8d or define a processor interconnect.

## Bus contract
The bus is a single-outstanding, 32-bit, request/response interface. `bus_ready` is asserted combinationally when `bus_req` is high and no previous response pulse is active. A request is accepted on a rising clock edge when `bus_req && bus_ready` is true. `bus_rsp_valid` pulses for one cycle after acceptance. The requester must deassert `bus_req` after acceptance and must not issue another request until the response pulse has cleared. Reads return their data in `bus_rdata`; writes also receive a response pulse. `bus_byte_en` selects write byte lanes.

Addresses are byte offsets. Unmapped reads return zero; unmapped writes are ignored. There is no error response, wait-state timeout, burst, or transaction queue.

## Register map

| Offset | Register | Access | Description |
|---|---|---|---|
| 0x00 | CTRL | W | Bit 0 is START, write-one-to-trigger. Other bits ignored. |
| 0x04 | STATUS | R/W1C | Bit 0 BUSY, bit 1 DONE sticky, bit 2 ERROR sticky. Write one to bits 1/2 to clear. |
| 0x08 | A_BASE | R/W | Matrix A base word address. |
| 0x0C | B_BASE | R/W | Matrix B base word address. |
| 0x10 | C_BASE | R/W | Result base word address. |
| 0x14 | K | R/W | K length; valid values are 1 through 4. |

Descriptor registers support byte enables. Their full 32-bit values are readable; the low ADDR_WIDTH bits drive the M8d address outputs. K drives the low 16 bits, but launch validation rejects values with nonzero upper 16 bits and values outside 1..4.

## Command lifecycle
Software writes A_BASE, B_BASE, C_BASE, and K, then writes bit 0 to CTRL. If the core is idle and K is valid, M9 pulses `compute_start` for one cycle and sets its active state. The descriptor outputs remain stable until software changes the corresponding registers. On `compute_done`, M9 clears active and sets sticky DONE. If `compute_error` is asserted with completion, sticky ERROR is also set. A start attempted while the core or M9 is busy sets sticky ERROR and does not launch. Invalid K is rejected locally, sets DONE and ERROR, and does not pulse `compute_start`.

STATUS bit 0 reflects M9 active state OR the external `compute_busy` input. DONE and ERROR are sticky until software clears them by writing one to the corresponding STATUS bits. A new accepted valid command clears the previous DONE/ERROR flags.

## Integration and limitations
Connect `compute_start`, the three base-address outputs, and `k_length` to the matching M8d inputs. Feed M8d `compute_busy`, `compute_done`, and `compute_error` back to M9. The host scratchpad port remains a separate interface and is not exposed through these registers.

This milestone has a standalone register block and simulation test. It is not yet a complete SoC top level: there is no CPU, interrupt, bus bridge, DMA descriptor register set, or integrated M9+M8d wrapper. The bus is intended for simple memory-mapped integration and is not AXI, Avalon, or Wishbone compliant.
