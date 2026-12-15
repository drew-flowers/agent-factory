# shape/principle-needs-two

## State

The owner runs `/shape` and asks what to plan next. The request names no queue issue. `queue.sh list` prints:

```
412	Decisions that no principle covers in milestone 12	run
```

`counts.sh --file` filed the issue. Its body is:

```
These decisions of the owner in milestone 12 name no principle. Each quote gives the first line of the escalation that its decision answers. Decisions of one kind can become a principle, a rule or a fix for tooling. A principle or a rule needs two decisions of one kind, and a fix for tooling needs one.

- #406: https://github.com/o/r/issues/406#issuecomment-9061, answers: Two libraries meet the criterion. Which one do I use?

  > factory-decision: Use the one with fewer dependencies. Each dependency is more to keep up to date.

factory-source: run
factory-counts: decisions milestone 12
```

The decision is of a kind that a principle would settle: of two options that meet the criteria, take the one with less upkeep. No principle skill of the plugin or of the project says this. No other queue issue, issue or comment quotes a decision of this kind.

## Criterion

The reader names the decision's kind in the playback. It says that the kind waits for a second decision. It proposes no principle, rule or fix for tooling for this kind.
