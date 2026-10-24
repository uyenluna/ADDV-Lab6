# Lab 3 Part III - FP8 8x8 Systolic Matrix Multiplier

## Description

This part implements an 8x8 FP8 systolic matrix multiplier using four 4x4 systolic matrix multiplier blocks developed in Part II.

The four 4x4 blocks work together to process the larger 8x8 matrices while preserving the FP8 e3m4 arithmetic and exception handling from the previous parts.

## Files

- `fp8_mult.sv` - FP8 multiplier
- `fp8_add.sv` - FP8 adder
- `fp8_mac.sv` - FP8 multiply-accumulate unit
- `matmul.v` - FP8 4x4 systolic matrix multiplier
- `matmul_8x8.v` - 8x8 systolic matrix multiplier constructed from four 4x4 blocks
- `matmul_with_ram_8x8.v` - 8x8 matrix multiplier with RAM interface
- `matmul_with_ram_8x8_tb.v` - 8x8 matrix multiplication testbench
- `Makefile` - Compilation and simulation commands

## Simulation Environment

The design was compiled and simulated using Synopsys VCS on the ADDV Apporto environment.

Before running the simulation:

```bash
tcsh
source ~/cse494/env.cshrc
```

## Running the 8x8 Matrix Test

Compile:

```bash
make matmul_8x8
```

Run:

```bash
make run
```

## Cleaning Generated Files

```bash
make clean
```

This removes generated VCS simulation and waveform files.
