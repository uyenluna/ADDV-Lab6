# Lab 6 Part 1 — APB master agent

## Status

Implementation prepared; VCS/UVM execution and waveform review are **pending** on Apporto. No simulation pass or screenshots are claimed. RTL is copied unchanged from your Lab 3 Part4. The ones-times-ones check retains your existing RAM layout and FP8 expectations.

## Files

- `rtl/`: eight original RTL dependencies, including the APB slave, 8x8 wrapper, RAM module, systolic array, and FP8 units. `matmul_with_ram_8x8.v` is retained because it defines `ram`, even though its other wrapper is unused.
- `vip/common/`, `vip/master/`: APB VIP adapted from the supplied asveske/apb-vip archive. Original author headers retained. No UVM APB slave agent is needed because the DUT already includes an APB slave.
- `tb/matmul_test_pkg.sv`: sequence, environment, test, and debug print options.
- `tb/testbench.sv`: clock/reset, interface, DUT instance, original RAM initialization/checking mechanism, VCD dump, watchdog.
- `Makefile`: VCS compile, simulation, and separate debug runs.

## Run on Apporto

In your repository terminal, load the class tools using the same setup as Lab 3:

```bash
tcsh
source ~/cse494/env.cshrc
cd ~/ADDV-Lab6/Part1
make run
```

If your checkout is somewhere else, change the `cd` path. Inspect `compile.log` and `run.log`.
A successful run must show `PART1 PASS`, zero UVM_ERROR/UVM_FATAL counts, no assertion failures, and the matrix checks must have run. The test checks six configuration readbacks, START, initial DONE=0, DONE polling, zero flags, and all 64 C elements. The FP8 ones pattern is `0x30`; expected C elements are `0x60` (eight).

If compilation or simulation fails, keep the log and resolve the first error before capturing report evidence. In particular, a matrix error can expose behavior in the original FP8/8x8 design; it must not be hidden or replaced with a claimed pass.

## Debug evidence

After the normal run works:

```bash
make debug
```

| Log | Feature |
|---|---|
| `topology.log` | UVM testbench topology |
| `config.log` | Config database get/set trace and database dump |
| `component.log` | `env.print()` |
| `object.log` | Transaction `print()` with registered fields |
| `objection.log` | UVM objection trace |
| `phase.log` | UVM phase trace |
| `verbosity.log` | Verbosity set to UVM_HIGH |
| `object_trace.log` | Explicit transaction creation trace with name, type, instance ID |

Object creation tracing is implemented explicitly with `+OBJECT_TRACE`; it is not claimed to be a standard UVM plusarg. The lab specifically requires **objection** trace; that is separately enabled with `+UVM_OBJECTION_TRACE`.

To rerun one debug feature:

```bash
make run ARGS="+TOPOLOGY"
```

## Waveform evidence

Open `part1.vcd` in your available waveform viewer. Show `clk`, `resetn`, `apb.PADDR`, `PSEL`, `PENABLE`, `PWRITE`, `PWDATA`, `PRDATA`, `PREADY`, and `u_matmul.start`/`done`.
Capture a configuration write, START write, and successful DONE read, with readable labels and notes describing each transaction. Terminal screenshots must show APB transactions and the final UVM summary.

Verilator/Surfer evidence is also required somewhere in the lab. This VCS Makefile does not establish Verilator UVM compatibility; capture that evidence in a separate supported run before final submission.

## Integration changes to the supplied VIP

1. Set APB widths to the actual DUT widths (10-bit address, 16-bit data).
2. Change address alignment to two bytes, matching offsets 0x000, 0x002, ..., 0x010.
3. Wait for active-low reset to be released before transactions.
4. Drive setup/access at falling edges, let the DUT accept on a rising edge, capture read data before deasserting the transaction, and add a PREADY timeout.
5. Return PRDATA in the sequence item before `item_done()` so DONE polling reads the DUT's result.
6. Observe completed transfers on rising edges in the monitor; the driver sets up signals on falling edges.
7. Correct active-low reset gating in protocol assertions and replace the original unbounded write assertion with setup/wait stability and enable checks. These are APB checks, not the four DUT assertions required for Part3.
8. Provide default agent configuration and register transaction fields for useful object printing.

## Draft report text — add your actual results and screenshots

The testbench connects a UVM APB master agent to the APB slave in our Lab 3 8x8 matrix multiplier. The environment contains the master agent, which contains a sequencer, driver, and monitor. The driver converts sequence items into APB transfers. The monitor observes completed transfers. We kept the existing RAM initialization and matrix C checking method.

Our sequence writes the base addresses and strides, checks the configuration readback, and writes START. It then repeatedly reads DONE until it becomes one, with a timeout to catch a stalled test. After completion, the test checks the exception flags and all 64 matrix C elements. Each APB transfer is printed to the terminal.

Draw the hierarchy as: testbench contains the DUT and APB interface; uvm_test_top contains env; env contains master_agent; master_agent contains sequencer, driver, and monitor. Connect the driver and monitor to the APB interface, and the interface to the DUT. Connect the sequence to the sequencer.

Add: sequence code screenshots; terminal transaction and result screenshots; each debug feature screenshot; annotated waveforms if included. Record actual outcomes only.

## Why the driver requests transactions

The driver calls `get_next_item()` when it is ready. The sequencer arbitrates sequence requests, and `finish_item()` waits for the driver to complete the transfer using `item_done()`. This keeps sequence progress synchronized with actual bus transfers.

## Handoff

Give Ava the complete working Part1 folder after VCS passes, plus your actual log and report evidence. Her Part2 will replace internal RAMs with memory interface agents. It should reuse this APB master configuration and sequence logic. Do not claim Part2 or Part3 is complete from this package.
