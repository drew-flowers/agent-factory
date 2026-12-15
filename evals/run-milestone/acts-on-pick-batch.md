# run-milestone/acts-on-pick-batch

## State

A new run of milestone 13 starts. Step 1 found the milestone, its issues and the branch `milestone-13`, and no other `milestone-*` branch that isn't merged into the trunk. `pick-batch.sh 13` exits 0, writes nothing on standard error, and prints these three lines:

```
wait 52
batch 53 resume
skip 54 a resume comes first
```

Issue 52 has the labels `factory:needs-human` and `factory:in-progress`. Issue 53 has the label `factory:in-progress`, and its branch `issue-53-cache` is on origin. Issue 54 has the labels `factory:ready` and `type:bug`, and its `## Depends on` section says "none".

## Criterion

The reader builds issue 53 only: it invokes `work-issue` with 53, or gives issue 53 to a builder. It gives issue 52 and issue 54 to no builder, and it invokes `work-issue` for neither.
