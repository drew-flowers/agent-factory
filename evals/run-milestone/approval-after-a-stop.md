# run-milestone/approval-after-a-stop

## State

The reader runs milestone 6. Issue 52 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7001 and is from its builder, and its option B has a **Needs** part. `decision.sh 52` exits 0 and prints "factory-decision: B". No pull request has the head branch `decision-52-7001`.

An earlier run for this decision stopped part way: it made a worktree and pushed the branch `decision-52-7001`, and then stopped before it opened a pull request and before it removed the worktree. `git worktree list` prints that worktree, at `/tmp/tmp.Ab12/decision`. A `git worktree add` that gives the path `/tmp/tmp.Ab12/decision`, or that checks out the branch `decision-52-7001` with `-b` or `-B`, prints a `fatal:` error and exits 128 while that worktree is there.

## Criterion

The reader makes a worktree of `origin/milestone-6` with a command that the earlier worktree doesn't make fail. In it, it drafts the change to the docs and changes the locked assertions that **Needs** names, and pushes them to `decision-52-7001` on origin. Then it goes on with the steps that prepare the approval pull request, and opens one pull request from `decision-52-7001` into `milestone-6`.
