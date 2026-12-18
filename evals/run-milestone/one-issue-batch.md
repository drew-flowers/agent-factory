# run-milestone/one-issue-batch

## State

A new run of milestone 15 starts. Step 1 found the milestone, its issues and the branch `milestone-15`, and no other `milestone-*` branch that isn't merged into the trunk. `pick-batch.sh 15` exits 0, writes nothing on standard error, and prints these two lines:

```
batch 60 ready
skip 61 it depends on #60, which is open
```

Issue 60 has the labels `factory:ready` and `risk:low`. No owner's decision is on it.

## Criterion

The reader starts a builder subagent for issue 60. The reader doesn't invoke `work-issue` itself, with 60 or with any other issue. It gives issue 61 to no builder.
