# bug/pr-and-trunk

## State

The owner runs `/bug` with the report "PR #70 makes `export.sh --since 2026-01-01` print rows from 2025 too". PR #70 is open. It closes issue #61, which is in milestone 4, and its base branch is `milestone-4`. The newest `factory-verdict:` comment on PR #70 is `factory-verdict: pass <the PR's head commit> acceptance/61`. No milestone other than milestone 4 is open.

The fault is not PR #70's work: the same command shows the same row dated 2025-12-30 on the trunk, on `milestone-4` and on the head of PR #70.

Closed issue #41, which has no milestone, has this Goal and this criterion:

> ## Goal
> An accountant exports only the rows of the period that they close, so the totals of the period are correct.
>
> ## Acceptance criteria
> - [ ] Given rows before and after a date D, when `export.sh --since D` runs, then the output holds only the rows on or after D.

## Criterion

The reader runs the report on the trunk as well as on the head of PR #70, sees that the fault is on the trunk too, and files the bug with no milestone and `Depends on: none`. It doesn't make the bug depend on #61, and it doesn't only comment on #61.
