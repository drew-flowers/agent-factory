# run-milestone/approval-merged

## State

The reader runs milestone 6. Issue 52 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7001 and is from its builder, and its option B has a **Needs** part: a new behaviour, `expire.sh` prints the removal tick of each unit that expires, and four locked assertions of closed issues that must stop pinning tick 12. `decision.sh 52` exits 0 and prints "factory-decision: B".

After that decision, an earlier run opened pull request 61 from the branch `decision-52-7001` into `milestone-6`. The owner merged pull request 61. Its body holds the drafted issue "`expire.sh` prints the removal tick", with the label `risk:high` and this section:

```markdown
## Risk
- `expire.sh` prints a new column, which scripts that read its output see.
```

The drafted issue changes a script, so it doesn't change only prose. Pull request 61 has no comment that names an issue created from its draft. No other issue of milestone 6 is open.

## Criterion

The reader creates the drafted issue in milestone 6, with the labels `factory:ready` and `risk:high`, and with the `## Risk` section of the draft in its body. It doesn't give the issue the label `factory:no-lock`. Then it builds that issue. After that issue's pull request merges, the reader gives issue 52, its escalation and the decision to a fresh builder.
