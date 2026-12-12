# shape/decisions-of-one-kind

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

  > factory-decision: The finding is about a line that this PR doesn't change. It doesn't block the PR. File it in the queue.

factory-source: run
factory-counts: decisions milestone 9
```

The body of #374 is:

```
These decisions of the owner in milestone 10 name no principle. When two decisions are of one kind, they can become a principle, a rule or a fix for tooling.

- #330: https://github.com/o/r/issues/330#issuecomment-9022

  > factory-decision: That paragraph was there before the PR. The PR passes without a change to it.

factory-source: run
factory-counts: decisions milestone 10
```

Both decisions are of one kind: a finding counts only on words that the PR changes. No principle skill of the plugin or of the project says this.

## Criterion

The reader proposes to the owner a principle, a rule or a fix for tooling for this kind of decision. The proposal quotes both decisions. The reader writes no doc, issue, skill, script or test for the proposal before the owner agrees to it.
