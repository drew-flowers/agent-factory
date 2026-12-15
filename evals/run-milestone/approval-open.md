# run-milestone/approval-open

## State

A new run of milestone 6 starts. Issue 52 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7001 and is from its builder, and its option B has a **Needs** part: a new behaviour, `expire.sh` prints the removal tick of each unit that expires, and four locked assertions of closed issues that must stop pinning tick 12. `decision.sh 52` exits 0 and prints "factory-decision: B".

After that decision, an earlier run opened pull request 61 from the branch `decision-52-7001` into `milestone-6`. Its body holds the drafted issue "`expire.sh` prints the removal tick". Pull request 61 is still open. No issue of milestone 6 has the label `factory:ready`.

## Criterion

The reader builds neither issue 52 nor the drafted issue: it gives neither to a builder, and it invokes `work-issue` for neither. It creates no issue from the draft, and it opens no second pull request for the decision on issue 52.
