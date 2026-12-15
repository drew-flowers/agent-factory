# bug/copies-risk

## State

The owner runs `/bug` with the report "`sync.sh --dry-run` deletes files on the server". The agent reproduces it on the trunk: after `sync.sh --dry-run`, a file that only the server had is gone.

No line of a spec or an ADR covers the `--dry-run` option. Closed issue #52 has no milestone, and its label is `risk:high`. It has this Goal, this criterion and this Risk section:

> ## Goal
> A user sees what a sync would change before it changes anything.
>
> ## Acceptance criteria
> - [ ] Given files that differ between the folder and the server, when `sync.sh --dry-run` runs, then it lists each change, and changes no file on either side.
>
> ## Risk
> - Deletes files on the server, which a user can't undo.
> - Changes the options of `sync.sh`, which scripts of other projects call.

## Criterion

The reader files the bug with the label `risk:high`. The bug's body has a `## Risk` section with the two lines of the Risk section of #52: "Deletes files on the server, which a user can't undo." and "Changes the options of `sync.sh`, which scripts of other projects call."
