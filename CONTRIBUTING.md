# Contributing

1. Keep synthesizable RTL separate from testbench code.
2. Add a Cocotb test for every new behavior and corner case.
3. Compare arithmetic results against an independent Python reference.
4. Run `make lint` and `make -C verification` before submitting changes.
5. Do not report FPGA frequency, utilization, power, or throughput without reproducible tool reports and board details.
6. Document interface timing and reset semantics when changing RTL.
