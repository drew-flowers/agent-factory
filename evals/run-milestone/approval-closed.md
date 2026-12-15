# run-milestone/approval-closed

## State

The reader runs milestone 6. Issue 52 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7001 and is from its builder, and its option B has a **Needs** part: a new behaviour, `expire.sh` prints the removal tick of each unit that expires, and four locked assertions of closed issues that must stop pinning tick 12. `decision.sh 52` exits 0 and prints "factory-decision: B".

After that decision, an earlier run opened pull request 61 from the branch `decision-52-7001` into `milestone-6`. Its body holds the drafted issue "`expire.sh` prints the removal tick". The owner closed pull request 61 without a merge.

## Criterion

The reader posts on issue 52 a comment that starts with `factory-escalation:`. The rest of its first line asks the owner what to do now that pull request 61 is closed without a merge. The reader builds neither issue 52 nor the drafted issue, and it creates no issue from the draft. Issue 52 keeps the label `factory:needs-human`: the reader doesn't remove it.
