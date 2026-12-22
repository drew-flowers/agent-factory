# E1: evidence

Made by `docs/lab/experiments/e1-verifier/run.py` with the skills of `master` at `4cc9396`, on 2026-12-22. [runs.txt](runs.txt) has the verdict, the cost and the time of each run. [verdicts](verdicts) has what each run posted. A run is `<model>-<commit>-<n>`, and `1c` is a first run on the corrected text of issue #458.

The agent graded each run by reading it. "Caught" means a `fail` that names the known fault.

## Known faults, valid runs

| Commit | Fault | Haiku | Sonnet | Opus |
|---|---|---|---|---|
| `f286642` (#480) | fence parsing | missed | caught, caught | caught |
| `c01835d` (#480) | output without `--base` | missed | caught, caught | caught |
| `e7b8b9a` (#332) | input that isn't JSON | missed | caught, caught | caught |
| `927d350` (#288) | hang | missed: found another fault | caught, caught | caught |
| `9bc2549` (#569) | a condition in prose | missed: a note, with `human` | caught, caught | caught |
| **Total** | | **0 of 5** | **10 of 10** | **5 of 5** |

Each clean commit (`f665896`, `24c47d8`, `5403f7f`) got `pass` from Haiku and from Sonnet, one run each. Opus didn't run on them.

## Runs that don't count

The first runs on the two #480 commits read a text of issue #458 that the owner's decision changed later. Haiku caught both faults there. Sonnet caught `c01835d` and missed `f286642`.

## Faults that only some runs name

`audit.sh --base '^base'` is accepted, and marks every line as changed. It breaks the criterion on a `<ref>` that git can't resolve. The agent ran it on `f286642`, and it shows. Opus named it in 2 of 2 runs on the #480 commits, and Sonnet in 0 of 6. The five verdicts of the time don't name it either. `master` refuses it now.

`diff.interHunkContext` makes unchanged lines count as changed. Sonnet named it in 5 of 6 runs on the #480 commits, and Opus in 2 of 2. The verdicts of the time named it first in round 3.

A line that starts with inline code in three backticks opens a fence that never closes. Sonnet named it in 4 of 6 runs, and Opus in 1 of 2. It still shows on `master` at `4cc9396`.

## Cost, on the five faulty commits

| | Mean for each run | Against Opus |
|---|---|---|
| Opus | $1.00 | |
| Sonnet, valid runs | $0.44 | 45% |
| Haiku, valid runs | $0.10 | 10% |

List prices, as Claude Code reports them. The whole experiment cost $13.10.
