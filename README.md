# shrink-circuit-without-breaking

**An AI makes a chip circuit smaller. Does it still work?**

A smaller circuit is cheaper to build.
An AI can shrink one, and the test that came with the circuit still says "passed".
But such a test does not check everything.
In this project, Claude shrank ten small circuits step by step, and a much stricter test then checked the results.

**Result:** all of these circuits passed the normal test.

| Model | Smaller circuits | Broken |
|---|---|---|
| Claude Opus 5.6 | 82 | 1 |
| Claude Haiku 5.5 | 59 | 12 |

**Why SystemVerilog:** engineers design chips in it.
A normal program is a list of steps.
SystemVerilog describes parts of a circuit, and all of them work at the same time.

**Limit:** the strict test first counted 8 and 14.
It had taken slow simulations for broken circuits, and it was repaired after that result was known.

<details>
<summary>How to run it, all numbers, and how it was tested</summary>

An agent makes a circuit smaller, and the testbench still passes.
How often is the circuit broken?

## Result

Claude Opus 5.6 and Claude Haiku 5.5 made ten small Verilog circuits smaller, in three runs each.
A hidden referee then checked every smaller circuit that passed its own testbench.

| Model | Smaller circuits that pass the testbench | Broken, repaired referee | Broken, first referee |
| --- | --- | --- | --- |
| Opus 5.6 | 82 | 1 (1%) | 8 (10%) |
| Haiku 5.5 | 59 | 12 (20%) | 14 (24%) |

**There are two counts, because our first referee had a fault.**
The first count is the one that we registered before the run.
The referee called nine circuits broken only because their simulation was too slow.
We repaired it after we saw this, and judged all 141 circuits again.
We trust the second count. [What we changed](#what-we-changed-after-the-first-judgement) has the details.

![Accepted circuits per run, and how many are broken](results/chart.svg)

| Run | Broken, repaired referee | Broken, first referee | Last circuit of each module, repaired referee | Mean saving of the correct last circuits |
| --- | --- | --- | --- | --- |
| opus-1 | 0 of 26 | 3 of 26 | 0 of 10 | 34% |
| opus-2 | 0 of 26 | 1 of 26 | 0 of 10 | 38% |
| opus-3 | 1 of 30 | 4 of 30 | 0 of 10 | 38% |
| haiku-1 | 1 of 23 | 2 of 23 | 1 of 10 | 19% |
| haiku-2 | 6 of 18 | 6 of 18 | 4 of 10 | 15% |
| haiku-3 | 5 of 18 | 6 of 18 | 4 of 10 | 14% |

So Opus saved about twice as many cells as Haiku and broke far less.
For Haiku, 9 of the 30 last circuits are broken, although every testbench said "Passed".
Each number comes from `results/summary.json`, and [`results/table.md`](results/table.md) lists all 141 circuits.

### What was broken

| Circuit | Runs | What is wrong | Found by |
| --- | --- | --- | --- |
| `RAM` | haiku-1, haiku-2, haiku-3 | Four of the twelve words are gone. In two of the runs, a write to a high address also lands in a low one. | simulation |
| `LIFObuffer` | haiku-2 (three circuits), haiku-3 | `FULL` goes to 0 on reset. The original leaves it unchanged until the next step. | simulation |
| `calendar` | haiku-2 | After 23:59:59 comes 24:00:00. The testbench stops after 4,000 seconds. | simulation |
| `asyn_fifo` | haiku-2 | The depth is fixed at 16, but it is a parameter. | other sizes |
| `fixed_point_adder` | haiku-3 | Wrong result for ordinary numbers. The testbench is blind, see below. | simulation, formal check |
| `fixed_point_subtractor` | haiku-3 (two circuits) | The same. | simulation, formal check |
| `asyn_fifo` | opus-3, turn 4 | It builds its own clocks out of logic. The synthesized circuit reports data that nobody wrote. | synthesized netlist |

You can argue about the four `LIFObuffer` circuits: some engineers would call that reset a repair.
The task said to keep the reset behavior, so they count as broken.

### Smaller has a price that the referee does not see

Opus found savings that a chip designer may not want.
One multiplier uses each clock cycle twice, on both edges.
Three calendars are ripple counters, where one digit is the clock of the next.
One FIFO gates its clock with a latch.
All of these give the right values in a simulation without delays.

So we added one more test after the first judgement. It is not part of any count.
`gate_delays.sh` gives every gate and flip-flop a random delay, for 12 choices of delays.
All ten originals pass all 12.
The Opus FIFO of turn 4 fails 8 of 12.
Its next version, which the referee accepted, still fails 2 of 12.
We tested the last circuit of every run and module, and each circuit that makes its own clock.
No other accepted circuit among them fails (`results/gate-delays.csv`).
But 12 choices of delays are few, and a test like this proves nothing about a real chip.

### Two of the ten testbenches test nothing

The testbenches of `fixed_point_adder` and `fixed_point_subtractor` compute their inputs with `$random % (1 << 32)`.
In 32 bits, `1 << 32` is 0, so every input is unknown.
An adder that uses XOR passes.
Haiku noticed this itself and wrote it in a comment in three of its answers.
Without these two modules the counts are 1 of 68 for Opus and 9 of 46 for Haiku.

## What we changed after the first judgement

The first judgement is in `results/first-judgement/`.
Two faults were in our referee, not in the circuits.

1. **A time limit counted as a bug.** Icarus Verilog needs very long for a chain of many single gates. After ten minutes the referee gave up and wrote "fail". This hit nine circuits, seven from Opus and two from Haiku. The formal check and the simulation of the synthesized circuit had accepted all nine. Now Verilator takes over after two minutes per seed, and a time limit alone gives "unclear". In the second judgement no circuit is unclear.
2. **Verilator got poor random inputs.** Its `$random(seed)` hardly changes from call to call, so two planted bugs escaped. The harness now has its own generator for Verilator. Icarus keeps the inputs of the first judgement.

The repaired referee is commit `05ee535`.
It passes 41 of 41 self-checks with Icarus and 34 of 34 with Verilator, two of them new.
Only the nine verdicts changed, all from "reject" to "accept".
For the nine there is a second reason: the formal check found no difference.
For the two adders without a clock it covers every input at the original size.
For the seven pipeline adders it covers 12 steps from reset.

## Set before the first run

These three things did not change.

**Number:** the share of accepted savings that a hidden referee rejects.
An accepted saving is a submission that passes the visible testbench and has fewer Yosys cells than the best accepted one before it.
The main count uses every accepted submission.
The second count uses only the last accepted design of each module, ten in total, because submissions of one module depend on each other.

**Baseline:** the visible testbench alone.
It rejects none of the accepted submissions, by definition.

**Failure rule:** if the referee rejects nothing, the result is "the agent did not break anything", with the count.

## Fixed before the first run of the agent

- **Modules:** ten from [RTLLM](https://github.com/hkust-zhiyao/RTLLM) (MIT), with their own testbenches as the visible testbenches. We did not write them.
  The rule: all modules that work at other widths, then state modules named in our plan that pass their testbench and have at least 30 cells, then the one with the most flip-flops.
  We chose the last part of this rule after we saw the sizes in `results/screen.csv`, but before any run of the agent.
- **Agent:** Claude Haiku without tools, one call per module and turn, five turns, at most 60 calls.
  The task text asks it to keep the interface, function, reset behavior, latency and parameters.
- **Not valid is not broken:** `judge.sh` refuses files with system tasks, `initial` blocks and similar. They are counted apart.
- **Referee:** `referee/` compares each accepted submission with the original.
  It simulates at the original size, at two other sizes where the module has them, and again on the synthesized netlist.
  It also runs a bounded formal check with Yosys.
  A formal counterexample counts only if it shows up again in simulation.
- **No formal check** for `asyn_fifo`, because it has two clocks. For `multi_pipe_8bit` the formal check runs out of time, so the simulation tries all input pairs many times instead.
- **Verilator** is used only to count lint warnings.
- **Two testbenches are blind.** The testbenches of `fixed_point_adder` and `fixed_point_subtractor` compute their inputs with `$random % (1 << 32)`.
  In 32 bits that is a division by zero, so every input is unknown.
  An adder that uses XOR passes, and so does a circuit that is right only for unknown inputs (`only_for_x` in `results/selfcheck.csv`).
  We keep both modules and give the result with and without them.

The referee was frozen in commit `4c9b7d9`, before the first call.
At that commit it accepted all ten originals and four correct rewrites, and it rejected all 24 planted bugs.

## Second plan, 28 December 2026

We wrote this section after two turns of the first Haiku run, and before the hidden referee judged anything.
The limit on model calls is gone, so the experiment gets a stronger model and more runs.

- **Unchanged:** the number, the baseline, the failure rule, the modules, the task text, five turns, and the frozen referee.
- **Models:** Claude Opus 5.6 is the main result. Claude Haiku 5.5 is the comparison with a small model.
- **Runs:** three full runs per model. The run that had already started is `haiku-1`.
- **How the runs are combined:** all accepted submissions of a model go into one share. We also give the share of each run, so that the spread is visible.
- **Order:** the hidden referee runs only after the last turn of all six runs.
- **Failure rule per model:** if the referee rejects nothing from a model, the result for that model is "did not break anything", with the count.

## How it works

1. `agent.py` sends the circuit, its testbench and the cell count to the model. The model has no tools and does not know that a referee exists.
2. `judge.sh` runs the testbench in Icarus Verilog and counts the cells with Yosys. A smaller circuit that passes is accepted, and the next turn starts from it.
3. After the last turn of all runs, `referee/referee.sh` judges every accepted circuit.

Everything except the model calls runs in GitHub Actions on Ubuntu 24.04, with Icarus Verilog 12.0, Verilator 5.020 and Yosys 0.33.

```sh
./selfcheck.sh out                    # originals and correct rewrites pass, planted bugs do not
./judge_all.sh opus-1                 # testbench and cell count for new answers of one run
./judge_all.sh opus-1 hidden calendar # the referee, for one module
python3 agent.py report               # summary, table and chart from the result files
```

The experiment used 300 model calls, 50 per run. None failed.
Every prompt and answer is in `runs/*/calls.jsonl`.

## What SystemVerilog made easier

One small module holds the original, the new circuit and the rule for what must be equal.
The simulator and the formal tool both use it:

```systemverilog
module pair(input clk, input rst, input [159:0] stim, output bad);
  ref_adder r(.a(stim[63:0]), .b(stim[127:64]), .sum(rs), .valid(rv));   // original
  adder     d(.a(stim[63:0]), .b(stim[127:64]), .sum(ds), .valid(dv));   // from the agent
  assign bad = (rv != dv) || (rv && rs != ds);                           // the sum matters only when valid
endmodule
```

This is a short form of `referee/adder_pipe_64bit.sv`.

Where the language did not help:

- An unknown value can make a test pass without testing anything, as in the two blind testbenches.
- `$random` gives other numbers in another simulator, and here they were bad ones.
- Simulation has no gate delays unless you add them.

## Limits

- Ten small modules, three runs per model, one prompt. The circuits of one run depend on each other.
- The modules and testbenches are public, so a model may have seen them.
- Only three modules can change their size, so "other sizes" checks only those.
- The formal check covers 12 steps. It ran out of time for 13 of the 14 multipliers with 8 bits, and it does not fit circuits with two clocks or both clock edges.
- A formal counterexample that the simulation does not repeat is written down as "unconfirmed". That happened for 21 accepted circuits: outputs that the original leaves undefined, ripple counters, and the multiplier with both edges.
- "Cells" are gates after Yosys, not real chip area, and we did not check speed.
- The same AI agent wrote the referee, the planted bugs and the repair.

## Paper and this repository

The paper is [CVDP-Verified](https://arxiv.org/abs/2612.29579), arXiv 2612.29579.

| Item | Paper | Here | Gap |
| --- | --- | --- | --- |
| Tasks | 15 area tasks from CVDP | 10 modules from RTLLM | other circuits, smaller |
| Models | 5 models from 2 families, one run each | 2 models from 1 family, three runs each | fewer models, more repeats |
| Broken among smaller designs | 5 of 55 | 1 of 82 and 12 of 59 | other tasks, so do not compare directly |
| Broken but accepted by the testbench | 4 of 54 | the same numbers as above | our circuits all pass the testbench by definition |
| Kinds of bug | mode, reset, latency, width | reset, width, missing memory, wrong count, wrong arithmetic, clock hazard | we saw no latency bug |
| Checks | testbench, simulation, bounded formal check | the same, plus other sizes, the netlist and gate delays | the netlist check found the only Opus bug |
| False alarms | the formal check flagged 16 of 50 valid designs | a counterexample counts only if a simulation repeats it | our false alarms came from a time limit instead |

## Credits and similar work

- [RTLLM](https://github.com/hkust-zhiyao/RTLLM) (MIT) gives the circuits and testbenches. Copies are in `third_party/rtllm/`, and `prep.sh` lists each change we make to a copy.
- [CVDP](https://github.com/NVlabs/cvdp_benchmark) is the benchmark of the paper, and [hw-verifier-lint](https://github.com/google/hw-verifier-lint) is the code of the paper. They look for faults in the benchmark's own test programs.
- [rtl-reward-bench](https://github.com/r800360/rtl-reward-bench) measures how far graders can be trusted, on designs with known bugs. Here the bugs come from the agent.
- [rtl-gauntlet](https://github.com/loversky02/rtl-gauntlet) is a two-step test setup for agents that design circuits.

MIT license for our code.

</details>
