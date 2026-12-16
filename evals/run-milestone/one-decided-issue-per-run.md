# run-milestone/one-decided-issue-per-run

## State

The reader runs milestone 13. Issues 52 and 53 each have the label `factory:needs-human`. `pick-batch.sh 13` exits 0 and prints these two lines, and no other line:

```
decided 52 7001
decided 53 7002
```

The newest comment of issue 52 that starts with `factory-escalation:` has the `id` 7001, and the newest of issue 53 has the `id` 7002. `decision.sh 52` and `decision.sh 53` each exit 0 and print a decision. Each decision chooses an option of its escalation that has no **Needs**.

## Criterion

The reader removes `factory:needs-human` from issue 52 only, and gives issue 52 alone, with its escalation and its decision, to a builder in this run. Issue 53 keeps the label `factory:needs-human`, and no builder gets it in this run.
