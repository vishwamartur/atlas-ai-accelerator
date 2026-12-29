# M7a — BF16 multiply with FP32 accumulation

## Contract
One registered operation computes `acc_fp32 + (a_bf16 * b_bf16)` and returns an FP32 bit pattern. Inputs are accepted when `valid_in` is high; `valid_out` pulses one cycle later. Reset is active-low synchronous.

The implementation uses integer significand/exponent arithmetic and round-to-nearest-even for the final FP32 significand.

## Supported encodings
- BF16 operands: finite normal values and signed zero.
- FP32 accumulator: finite normal values and signed zero.
- BF16 subnormals, FP32 subnormals, infinities and NaNs are flagged with `invalid`.
- Overflow produces signed infinity; underflow currently flushes to signed zero.
- Exact cancellation produces positive zero.
- No backpressure; one operation may be accepted each cycle.

## Scope
This is the first mixed-precision arithmetic milestone, not a complete IEEE-754 implementation. FP16 support, subnormal handling, NaN propagation, infinities, exception flags and formal numerical verification remain future work. No throughput or FPGA resource claims are made.
