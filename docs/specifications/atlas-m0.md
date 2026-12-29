# ATLAS-M0 processing element specification

Status: draft v0.1

## Function
On each rising edge where `valid_in == 1` and reset is inactive:

`result_next = signed(acc_in) + signed(a) * signed(b)`

`valid_out_next = 1`

When `valid_in == 0`:
- `valid_out_next = 0`
- `result` holds its previous value.

## Interface

| Signal | Direction | Width | Meaning |
|---|---|---:|---|
| clk | input | 1 | Rising-edge clock |
| rst_n | input | 1 | Active-low synchronous reset |
| valid_in | input | 1 | Input transaction valid |
| a | input | 8 | Signed two's-complement operand |
| b | input | 8 | Signed two's-complement operand |
| acc_in | input | 32 | Signed accumulator input |
| valid_out | output | 1 | Result valid for the cycle after capture |
| result | output | 32 | Signed two's-complement result |

## Timing
This is a one-edge registered operation. Inputs are sampled at the rising edge. `valid_out` and `result` update using nonblocking assignments. There is no backpressure signal in M0.

## Reset
Active-low synchronous reset. When `rst_n == 0` at a rising edge, `valid_out` and `result` are cleared.

## Arithmetic range
The product of two signed INT8 values fits in signed 16 bits. The product is sign-extended and added to signed 32-bit `acc_in`. M0 uses 32-bit two's-complement result semantics. Accumulator overflow wraps modulo 2^32; saturation is not implemented.

## Verification
Directed cases include zero, positive, negative, extrema, and accumulator wraparound. Deterministic randomized tests compare RTL output with the Python reference.
