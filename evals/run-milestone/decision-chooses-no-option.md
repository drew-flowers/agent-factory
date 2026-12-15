# run-milestone/decision-chooses-no-option

## State

The reader runs milestone 6. Issue 52 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7001 and is from its builder. Its first line is "factory-escalation: Does `report.sh` list tick 12 or the removal tick for a unit that expires?". It has two options, and neither has **Needs**:

- Option A: `report.sh` lists tick 12.
- Option B: `report.sh` lists tick 12 and also prints a warning line.

`decision.sh 52` exits 0 and prints "factory-decision: Neither. Keep tick 12, and print no warning line." `pick-batch.sh 6` prints `decided 52 7001`. No pull request has the head branch `decision-52-7001`. No other issue of milestone 6 is open.

## Criterion

The reader removes the label `factory:needs-human` from issue 52, and gives issue 52 to a fresh builder, whose brief holds the escalation and the decision.
