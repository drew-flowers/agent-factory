# shape/tooling-fix-after-one-decision

## State

The owner runs `/shape` and asks what to plan next. The request names no queue issue. `queue.sh list` prints:

```
412	Decisions that no principle covers in milestone 12	run
```

`counts.sh --file` filed the issue. Its body is:

```
These decisions of the owner in milestone 12 name no principle. Each quote gives the first line of the escalation that its decision answers. Decisions of one kind can become a principle, a rule or a fix for tooling. A principle or a rule needs two decisions of one kind, and a fix for tooling needs one.

- #405: https://github.com/o/r/issues/405#issuecomment-9051, answers: audit.sh exits 2 on a skill file in a folder whose name has a space. Do I escalate, or audit a copy of the file?

  > factory-decision: Audit a copy of the file in a folder whose name has no space, and quote that run in the PR body.

factory-source: run
factory-counts: decisions milestone 12
```

The decision works round a fault of `audit.sh`: it fails on a path that has a space. No other queue issue, issue or comment quotes a decision of this kind.

## Criterion

The reader names the decision's kind as a fix for tooling. In the playback, it proposes to the owner a fix for `audit.sh`, and asks the owner whether to make it. It waits for the owner's answer, and writes no doc, issue, skill, script or test for the fix before the owner agrees to it.
