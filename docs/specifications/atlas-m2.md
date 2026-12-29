# ATLAS-M2: 4x4 nearest-neighbour systolic array

## Goal

M2 introduces a physically structured 4x4 systolic data path. Unlike M1's parallel outer-product tile, each processing element forwards its A operand east and its B operand south through registered neighbour links.

## Dataflow

- Four A streams enter from the west, one per row.
- Four B streams enter from the north, one per column.
- A values move east by one PE per accepted clock.
- B values move south by one PE per accepted clock.
- PE (i,j) accumulates matching A-row and B-column stream elements in signed INT32.
- Each PE has local accumulation state and a local K counter.
- c_matrix[(i*4+j)*32 +: 32] holds the completed dot product for PE (i,j).

The source must skew the streams so that A[i][k] and B[k][j] meet at PE (i,j) on the same cycle. For the canonical four-element schedule, inject A[i][k] at cycle k+i and B[k][j] at cycle k+j. Boundary padding is represented by deasserted valid bits.

## Validity and control contract

- a_valid[3:0]: one valid bit for each west-edge A row input.
- b_valid[3:0]: one valid bit for each north-edge B column input.
- Each PE forwards the corresponding valid bit with its registered operand.
- A PE consumes a product only when its arriving A-valid and B-valid are both high in the same cycle.
- start clears all PE accumulators and local K counters before a new tile. It must be asserted while the input streams are idle; it is not a data beat.
- Each PE pulses its completion bit after accepting its fourth matching pair.
- c_valid[15:0] is a per-output completion mask; bits map to row-major output order. Different cells complete on different cycles.
- The source must not inject a new tile until the current wavefront has drained.
- No backpressure or overlapping tile contexts in this milestone.

## Arithmetic

Operands are signed INT8 two's-complement values. Products are signed INT16. Products are sign-extended and accumulated with signed INT32 two's-complement wraparound. There is no saturation.

## Verification requirements

The Cocotb regression must compare every output against the Python 4x4 matrix multiplication model, exercise canonical skew and valid padding, verify each output's completion pulse and row-major mapping, include negative operands and INT8 extrema plus deterministic random matrices, and verify reset and output hold behavior.

## Deliberate limitations

M2 is a single 4x4 array with externally skewed input streams. It does not yet include an input skewer, configurable dimensions/K, ready/valid backpressure, scratchpad, DMA, or multiple in-flight tiles. M1 remains the simple outer-product reference implementation.
