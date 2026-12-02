# Lab 6 Part 3 — Assertions and Checker Reuse

## Overview

Part 3 extends the verification environment developed in Part 2 by adding SystemVerilog assertions to automatically verify the behavior of the matrix multiplier and its individual processing elements (PEs).

The assertions are reused across the design using SystemVerilog bind statements. Intentional errors are injected using force and release statements to demonstrate assertion failure detection.

## File Structure

- `rtl/` — Matrix multiplier RTL, FP8 arithmetic modules, APB slave, and external memory DUT wrapper.
- `vip/common/` — Common APB verification files.
- `vip/master/` — APB master agent.
- `vip/memory_slave/` — Custom memory slave agents reused from Part 2.
- `tb/matmul_test_pkg.sv` — UVM environment, sequences, and self-checking test.
- `tb/testbench.sv` — DUT instantiation, waveform generation, and error injection.
- `tb/matmul_assertions.sv` — Top-level assertions, PE assertions, and bind statements.
- `Makefile` — VCS, Verilator, Surfer, and GTKWave targets.

## Top-Level Assertions

| Assertion | Description |
|---|---|
| `a_start_launch` | Verifies that START launches the multiplier two clock cycles later. |
| `a_launch_done` | Verifies that a launched operation completes within 45 clock cycles. |
| `a_done_hold` | Verifies that DONE remains asserted while START remains high. |
| `a_c_write` | Verifies that matrix C writes occur during an active operation with known address and data values. |

## Processing Element Assertions

| Assertion | Description |
|---|---|
| `a_forward_a` | Verifies one-cycle forwarding of input A. |
| `a_forward_b` | Verifies one-cycle forwarding of input B. |
| `a_reset` | Verifies that reset clears outputs, accumulator, and exception flags. |
| `a_accumulator` | Verifies that the accumulator registers the expected FP8 adder result. |

## Assertion Reuse

SystemVerilog bind statements attach the assertion modules to the DUT without modifying the original RTL.

The PE assertion module is automatically instantiated across all 64 processing elements in the 8×8 systolic matrix multiplier.

## Running the Normal Simulation

After loading the course simulation environment in Apporto:

```bash
cd ~/ADDV-Lab6/Part3
make run
```

The normal simulation is expected to verify all 64 matrix C elements without assertion failures or UVM errors.

## Error Injection

Top-level error injection:

```bash
make run ARGS="+INJECT_TOP"
```

This test temporarily forces the DONE signal low to demonstrate top-level assertion failure detection.

Processing-element error injection:

```bash
make run ARGS="+INJECT_PE"
```

This test temporarily forces the output A signal of a processing element to an incorrect value to demonstrate PE assertion failure detection.

The forced signals are subsequently restored using release statements.

Assertion failures are expected during intentional error-injection simulations.

## Verilator and Surfer

After enabling the open-source tools:

```bash
make verilator
make surfer
```

Verilator compiles and simulates the SystemVerilog design and UVM testbench. Surfer displays the generated waveform for signal-level verification.

## Generated Files

- `compile.log` — VCS compilation output.
- `run.log` — VCS simulation results.
- `verilator.log` — Verilator simulation results.
- `part3.vcd` — Simulation waveform.

## Verification

The normal test checks the matrix multiplication results and assertion behavior. The error-injection tests demonstrate the ability of the assertions to detect incorrect DUT behavior.
