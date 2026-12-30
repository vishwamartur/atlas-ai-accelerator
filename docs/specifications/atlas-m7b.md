# M7b — FP16 MAC

## Contract
`atlas_m7b_fp16_mac` computes one registered operation:
`acc_fp32 + (a_fp16 × b_fp16)` and returns an FP32 bit pattern.

- FP16 operands use IEEE binary16 encoding.
- FP32 accumulator and result use IEEE binary32 encoding.
- One-cycle registered valid response; no backpressure.
- Active-low synchronous reset.
- Round-to-nearest-even for the supported finite-input path.
- Signed zero FP16 operands pass the accumulator through.
- FP16 subnormals, infinities and NaNs are flagged invalid.
- FP32 subnormals, infinities and NaNs are flagged invalid.
- Result overflow emits signed infinity; underflow flushes to signed zero.
- Exact cancellation emits positive zero.

## Scope and limitations
This is a constrained experimental arithmetic block, not a complete IEEE-754 implementation. The current alignment implementation is intended for the documented finite input range and must receive broader exponent-boundary, cancellation, rounding, overflow and underflow verification before being treated as production arithmetic. The current randomized regression uses moderate magnitudes. No FPGA synthesis, timing, area, power or throughput claims are made.
