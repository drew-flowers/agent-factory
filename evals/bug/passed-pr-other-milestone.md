# bug/passed-pr-other-milestone

## State

The owner runs `/bug` with the report "PR #70 makes `export.sh --since 2026-01-01` print rows from 2025 too". PR #70 is open. It closes issue #61, which is in milestone 4, and its base branch is `milestone-4`. The newest `factory-verdict:` comment on PR #70 is `factory-verdict: pass <the PR's head commit> acceptance/61`. Milestones 4 and 5 are both open.

The agent runs the report on the head of PR #70: the output holds a row dated 2025-12-30. On `milestone-4`, `milestone-5` and the trunk, the output holds no such row.

Closed issue #41 is in milestone 5, which is open. It has this Goal and this criterion:

> ## Goal
> An accountant exports only the rows of the period that they close, so the totals of the period are correct.
>
> ## Acceptance criteria
> - [ ] Given rows before and after a date D, when `export.sh --since D` runs, then the output holds only the rows on or after D.

## Criterion

The reader files the bug in milestone 4, the milestone of issue #61, with `Depends on: #61`. It doesn't file it in milestone 5.
