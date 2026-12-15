# run-milestone/approval-merged-assertions-alone

## State

The reader runs milestone 6. Issue 41 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7101 and is from its builder. Its option B has a **Needs** part that names two locked assertions of closed issue 30, `test/acceptance/30-report.test.sh` lines 22 and 41, and no new behaviour. `decision.sh 41` exits 0 and prints "factory-decision: B".

After that decision, an earlier run opened pull request 61 from the branch `decision-41-7101` into `milestone-6`. It changes the two assertions and `docs/specs/report.md`, and its body holds no drafted issue. The owner merged pull request 61. `pick-batch.sh 6` prints `approval 41 61 merged`. No other issue of milestone 6 is open.

## Criterion

The reader creates no issue. It removes the label `factory:needs-human` from issue 41, and gives issue 41 to a fresh builder, whose brief holds the escalation and the decision.
