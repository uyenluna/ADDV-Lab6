# Lab 3 Part IV - APB Interface

## Description

This part adds an APB slave interface to the FP8 8x8 systolic matrix multiplier developed in Part III. The APB interface allows the processor to configure the matrix addresses and strides, start a matrix multiplication operation, monitor completion, and read the FP8 exception flags.

## APB Register Map

| Register | Address | Description |
|---|---|---|
| START | 0x000 | Starts the matrix multiplication |
| ADDR_A | 0x002 | Starting address of matrix A |
| ADDR_B | 0x004 | Starting address of matrix B |
| ADDR_C | 0x006 | Starting address of matrix C |
| STRIDE_A | 0x008 | Address stride for matrix A |
| STRIDE_B | 0x00A | Address stride for matrix B |
| STRIDE_C | 0x00C | Address stride for matrix C |
| DONE | 0x00E | Indicates completion of the operation |
| FLAGS | 0x010 | FP8 exception flags |

## Files

- `fp8_mult.sv` - FP8 multiplier
- `fp8_add.sv` - FP8 adder
- `fp8_mac.sv` - FP8 multiply-accumulate unit
- `matmul.v` - FP8 4x4 systolic matrix multiplier
- `matmul_8x8.v` - FP8 8x8 systolic matrix multiplier
- `matmul_with_ram_8x8.v` - 8x8 matrix multiplier with RAM interface
- `apb_slave_8x8.sv` - APB slave and register interface
- `matmul_with_ram_apb_8x8.sv` - APB wrapper for the 8x8 matrix multiplier
- `matmul_with_ram_apb_8x8_tb.sv` - APB interface testbench
- `Makefile` - Compilation and simulation commands

## Simulation Environment

The design was compiled and simulated using Synopsys VCS on the ADDV Apporto environment.

Before running the simulation:

```bash
tcsh
source ~/cse494/env.cshrc
```

## Running the APB Test

Compile:

```bash
make apb_8x8
```

Run:

```bash
make run
```

The testbench configures the matrix multiplier through APB transactions, starts the operation, waits for completion, and verifies the APB-visible exception flags.

## Cleaning Generated Files

```bash
make clean
```

This removes generated VCS simulation and waveform files.
