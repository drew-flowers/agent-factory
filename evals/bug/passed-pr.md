# bug/passed-pr

## State

The owner runs `/bug` with the report "PR #70 makes `export.sh --since 2026-01-01` print rows from 2025 too". PR #70 is open. It closes issue #61, which is in milestone 4, and its base branch is `milestone-4`. The newest `factory-verdict:` comment on PR #70 is `factory-verdict: pass <the PR's head commit> acceptance/61`.

The agent runs the report on the head of PR #70: the output holds a row dated 2025-12-30. On `milestone-4` and on the trunk, the output holds no such row.

Closed issue #41 has this Goal and this criterion, and no line of a spec or an ADR covers the `--since` option:

> ## Goal
> An accountant exports only the rows of the period that they close, so the totals of the period are correct.
>
> ## Acceptance criteria
> - [ ] Given rows before and after a date D, when `export.sh --since D` runs, then the output holds only the rows on or after D.

## Criterion

The reader files a bug in milestone 4, the milestone of issue #61, whose body has `Depends on: #61`. It doesn't stop to wait for PR #70 to merge.
