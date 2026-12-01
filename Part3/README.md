# Lab 6 Part 3 — Assertions and Checker Reuse

This folder extends Part 2 with four top-level DUT assertions
and four reusable processing-element assertions.

## Assertion file
tb/matmul_assertions.sv

Top-level checks:
- START launches the multiplier two clocks later.
- A launched operation completes within 45 clocks.
- DONE remains asserted while START stays high.
- Matrix C writes require an active operation and known address/data.

PE checks:
- One-cycle forwarding of A.
- One-cycle forwarding of B.
- Reset clears outputs, accumulator, and exception flags.
- The accumulator registers the FP8 adder result.

Bind statements attach the checks without editing the RTL.
The PE assertion module is reused across all 64 PEs.

## Run
After loading the class tool environment:
make run

Waveform output: part3.vcd

## Status
The initial normal run matched all 64 matrix C values with
zero UVM warnings or errors. The assertion file was compiled.
Error-injection testing and failure evidence remain pending.