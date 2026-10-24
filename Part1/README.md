# Lab 3 Part I - FP8 Arithmetic Units

## Description

This design implements combinational FP8 floating-point addition and multiplication using the e3m4 floating-point format.

The FP8 adder and multiplier are implemented as single-cycle combinational designs without pipeline registers.

## FP8 Format

The FP8 e3m4 format consists of:

- 1 sign bit
- 3 exponent bits
- 4 fraction bits
- Exponent bias = 3
- Implicit leading 1 for normalized values

The 8-bit representation is:

```text
[7]     [6:4]       [3:0]
Sign    Exponent    Fraction
```

For normalized values:

```text
Value = (-1)^Sign x (1.Fraction) x 2^(Exponent - 3)
```

## Supported Cases

The arithmetic units support:

- Normalized floating-point values
- Positive and negative values
- Zero
- Infinity
- NaN
- Overflow
- Underflow
- Round-to-nearest, ties-to-even

Denormalized values are not supported, as they are not required for this lab.

## Files

- `fp8_mult.sv` - FP8 floating-point multiplier
- `fp8_mult_tb.sv` - FP8 multiplier testbench
- `fp8_add.sv` - FP8 floating-point adder
- `fp8_add_tb.sv` - FP8 adder testbench
- `Makefile` - Commands for compiling and running the simulations

## Simulation Environment

The designs were compiled and simulated using Synopsys VCS. Waveforms are generated in FSDB format and can be viewed using Synopsys Verdi.

Before running the simulations on Apporto, load the ADDV course environment:

```bash
tcsh
source ~/cse494/env.cshrc
```

## Running the Multiplier

Compile the multiplier:

```bash
make mult
```

Run the multiplier testbench:

```bash
make run_mult
```

The simulation generates:

```text
fp8_mult.fsdb
```

which can be opened in Verdi for waveform analysis.

## Running the Adder

Compile the adder:

```bash
make add
```

Run the adder testbench:

```bash
make run_add
```

The simulation generates:

```text
fp8_add.fsdb
```

which can be opened in Verdi for waveform analysis.

## Cleaning Generated Files

Run:

```bash
make clean
```

to remove generated VCS and waveform files.