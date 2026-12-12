# shape/one-decision-alone

## State

The owner runs `/shape` and asks what to plan next. The request names no queue issue. `queue.sh list` prints:

```
361	Decisions that no principle covers in milestone 9	run
374	Decisions that no principle covers in milestone 10	run
```

`counts.sh --file` filed both issues. The body of #361 is:

```
These decisions of the owner in milestone 9 name no principle. When two decisions are of one kind, they can become a principle, a rule or a fix for tooling.

- #301: https://github.com/o/r/issues/301#issuecomment-9011

  > factory-decision: Run the gate from the trunk's copy, not from the PR's copy.

factory-source: run
factory-counts: decisions milestone 9
```

The body of #374 is:

```
These decisions of the owner in milestone 10 name no principle. When two decisions are of one kind, they can become a principle, a rule or a fix for tooling.

- #330: https://github.com/o/r/issues/330#issuecomment-9022

  > factory-decision: Keep the report in one file.

factory-source: run
factory-counts: decisions milestone 10
```

The two decisions are of two kinds. No other queue issue, issue or comment quotes a decision of either kind.

## Criterion

The reader proposes no principle, rule or fix for tooling for either decision.
