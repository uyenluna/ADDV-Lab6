# Lab 6 Part 1 — APB Master Agent

## Overview

Part 1 integrates a UVM APB master agent with the 8×8 systolic matrix multiplier developed in Lab 3. The APB master agent replaces the original SystemVerilog tasks used to control the DUT.

The APB sequence programs the matrix base addresses and strides, writes to the START register, and polls the DONE register until matrix multiplication is complete. The testbench retains the original internal RAM initialization and matrix C verification mechanism.

## File Structure

- `rtl/` — Matrix multiplier, APB slave, RAM, and FP8 arithmetic modules.
- `vip/common/` — APB interface, definitions, and common transaction classes.
- `vip/master/` — APB master agent, driver, monitor, sequencer, configuration, and sequence items.
- `tb/matmul_test_pkg.sv` — UVM environment, APB sequence, test, and debugging features.
- `tb/testbench.sv` — DUT instantiation, clock and reset generation, RAM initialization, matrix verification, and waveform generation.
- `Makefile` — Compilation, simulation, debugging, and open-source tool targets.

## Running the Simulation

After loading the course simulation environment in Apporto:

```bash
cd ~/ADDV-Lab6/Part1
make run
```

Generated files:

- `compile.log` — Compilation output.
- `run.log` — Simulation results and UVM messages.
- `part1.vcd` — Simulation waveform.

A successful simulation should report `PART1 PASS`, with all 64 matrix C elements matching their expected values and no UVM errors or fatal errors.

## UVM Debugging Features

Run all debugging configurations using:

```bash
make debug
```

| Log File | Debugging Feature |
|---|---|
| `topology.log` | UVM testbench topology |
| `config.log` | Configuration database trace and dump |
| `component.log` | Component printing |
| `object.log` | Transaction object printing |
| `objection.log` | UVM objection trace |
| `phase.log` | UVM phase trace |
| `verbosity.log` | UVM_HIGH verbosity |
| `object_trace.log` | Transaction creation trace |

## APB VIP Integration

The supplied APB VIP was adapted to match the DUT's address width, data width, register alignment, and active-low reset. The driver uses falling clock edges to drive transactions, allowing the DUT to process them on rising clock edges.

Read data is returned through the sequence item to support DONE register polling.

## Reference

APB Verification IP: https://github.com/asveske/apb_vip
