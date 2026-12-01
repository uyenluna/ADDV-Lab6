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

## Install Part 1 in the existing Apporto repository

1. Download and extract this ZIP. The extracted `ADDV-Lab6` folder contains `Part1`, this README, and `.gitignore`.
2. In the existing repository, stay on `part1` (your screenshot already shows it). Move the old Lab 3 `Part1`, `Part2`, `Part3`, and `Part4` directories to a backup outside the repository. Do not delete your `.git` directory.
3. Copy the extracted `Part1` directory, README, and `.gitignore` into the existing repository.
4. Run the commands in `Part1/README.md`. This package still needs VCS verification in Apporto before handoff.

The original uploaded Lab 3 archive and APB VIP archive are unchanged. The cleaned Part1 keeps the eight RTL dependencies from Lab 3 Part4 and only the common/master VIP. The old non-UVM testbench, old Makefiles, other Lab 3 part folders, sample VIP testbench, Windows ModelSim Makefile, and VIP slave agent are excluded.

## Git

Check your current branch with `git branch --show-current`. Use `git switch part1` if it already exists, or `git switch -c part1` only if it does not.
After the VCS run passes, review `git status`, then commit your Part1 files.
Create `part2` from the working Part1 commit. Create `part3` from the integrated Part2 commit to retain all dependencies.
The remote repository was empty when inspected; this package has not been pushed or committed to your Apporto repository.

Your screenshot's fine-grained token only grants access to ADDV-Lab3. Revoke the exposed token. A replacement used for pushing needs ADDV-Lab6 repository access and Contents read/write. Never paste the token into code, a command, or a screenshot.
