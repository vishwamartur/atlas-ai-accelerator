# ATLAS roadmap

## M0 — Registered INT8 MAC PE
- [x] Define signed INT8 × INT8 + signed INT32 operation
- [x] Define one-cycle valid behavior
- [x] Add RTL, Python reference, Cocotb tests, lint and CI scaffold
- [ ] Execute tests in a supported local environment / GitHub Actions
- [ ] Review synthesis warnings and signedness

## M1 — 4x4 systolic array
- Define operand wavefront and PE connectivity
- Add deterministic array-level matrix multiplication tests
- Establish cycle-accurate latency model

## M2 — Array scaling
- Parameterize array dimensions
- Add output-stationary and weight-stationary scheduling experiments

## M3+ — Memory, control and training
- Scratchpad, DMA, scheduler, mixed precision, training kernels
- Intel FPGA implementation after selecting a supported board and Quartus edition
- ASIC exploration only after functional and FPGA validation
