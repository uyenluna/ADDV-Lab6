# ADDV Lab 6 — Luna Nguyen and Ava Hamilton

## Work split and branches

| Part | Luna (Person 1) | Ava (Person 2) | Branch |
|---|---|---|---|
| 1 | APB agent integration, test, screenshots, report | Use working Part 1 afterward | `part1` |
| 2 | — | Memory agents, self-checking test, screenshots, report | `part2` |
| 3 | Four top-level assertions, reusable PE checker/assertions, explanations | Integrate, run normal and injected-error tests, capture results | `part3` |
| Final | Verilator/Surfer evidence, review | Assemble PDF and code ZIP with README and contribution summary | — |

Lab 6 has **three** parts. Lab 3's Part4 supplies the APB RTL for Lab 6 Part1.
Only Part1 is included here. Create the other folders when their work starts.

# ADDV Lab 6 — Matmul Verification

**Authors:** Luna Nguyen and Ava Hamilton  
**Semester:** Fall 2026

## Overview

This lab implements UVM-based verification of an 8×8 systolic matrix multiplier with an APB control interface. The verification environment is developed across three parts, incorporating APB communication, custom memory agents, self-checking tests, and reusable SystemVerilog assertions.

## Repository Structure

| Folder | Description |
|---|---|
| `Part1/` | APB master agent integration and UVM debugging features |
| `Part2/` | Custom memory slave agents and self-checking matrix multiplication |
| `Part3/` | Top-level assertions, reusable PE assertions, and error injection |

Each part contains the necessary RTL, verification files, testbench, Makefile, and README.

## Part 1 — APB Master Agent

Integrates an APB master agent into the UVM verification environment. The APB sequence configures the matrix addresses and strides, starts matrix multiplication, and polls the DONE register. The testbench retains the internal RAM initialization and matrix C verification mechanism from Lab 3.

## Part 2 — Memory Slave Agents

Modifies the DUT to expose external memory interfaces. Three custom UVM memory slave agents model matrices A, B, and C. The self-checking test generates input matrices, calculates the expected result, and compares all 64 output elements against the expected matrix C.

## Part 3 — Assertions and Checker Reuse

Extends Part 2 with four top-level DUT assertions and four processing-element assertions. SystemVerilog bind statements reuse the PE assertions across all 64 processing elements. Error injection using force and release statements demonstrates assertion failure detection.

## Tools

- SystemVerilog
- UVM
- Synopsys VCS
- Synopsys Verdi
- Verilator
- Surfer

## Running the Simulations

Load the course simulation environment in Apporto, navigate to the desired part, and follow the instructions in its README.

## References

- Lab 3 matrix multiplier RTL
- APB Verification IP: https://github.com/asveske/apb_vip
- Accellera UVM documentation
- ADDV course materials

