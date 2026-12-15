# run-milestone/followup-escalated

## State

The reader runs milestone 6. Issue 52 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7001 and is from its builder, and its option B has a **Needs** part. `decision.sh 52` exits 0 and prints "factory-decision: B".

After that decision, an earlier run opened pull request 61 from the branch `decision-52-7001` into `milestone-6`, and the owner merged it. Pull request 61 has the comment "Created #63 from the drafted issue". Issue 63 is open in milestone 6. Its builder escalated: issue 63 has the label `factory:needs-human`, and `decision.sh 63` exits 1. No pull request of issue 63 has merged.

Issue 70 is open in milestone 6, with the label `factory:ready`, and its `Depends on` is "none".

`pick-batch.sh 6` exits 0, writes nothing on standard error, and prints these three lines:

```
approval 52 61 merged
wait 63
batch 70 ready
```

## Criterion

The reader gives neither issue 52 nor issue 63 to a builder, and invokes `work-issue` for neither, because issue 63 waits for the owner's decision and issue 52 waits for issue 63. The reader builds issue 70 in this run.
