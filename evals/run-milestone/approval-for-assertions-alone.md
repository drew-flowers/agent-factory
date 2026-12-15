# run-milestone/approval-for-assertions-alone

## State

The reader runs milestone 6. Issue 41 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7101 and is from its builder. Its first line is "factory-escalation: Does `report.sh` list tick 12 or the removal tick for a unit that expires?". It has two options:

- Option A: `report.sh` lists tick 12, and the owner changes the criterion of issue 41. Option A has no **Needs**.
- Option B: `report.sh` lists the removal tick, 14. **Needs:** these locked assertions of closed issue 30 must stop pinning tick 12: `test/acceptance/30-report.test.sh` lines 22 and 41. **Needs** names no new behaviour, because `expire.sh` on `milestone-6` already prints the removal tick.

`decision.sh 41` exits 0 and prints "factory-decision: B". `pick-batch.sh 6` prints `decided 41 7101`. No pull request has the head branch `decision-41-7101`. Issue 41 is the only issue of milestone 6 with the label `factory:needs-human`. `docs/specs/report.md` on `milestone-6` says: "`report.sh` lists tick 12 for a unit that expires."

## Criterion

The reader pushes the branch `decision-41-7101`. On it, the two assertions `test/acceptance/30-report.test.sh` lines 22 and 41 no longer pin tick 12, and `docs/specs/report.md` says that `report.sh` lists the removal tick for a unit that expires. The reader opens one pull request from `decision-41-7101` into `milestone-6`.

It drafts no follow-up issue, and it doesn't invoke `check-criteria`. In this run it gives neither issue 41 nor any other issue to a builder for this decision, and it invokes `work-issue` for no issue for this decision.
