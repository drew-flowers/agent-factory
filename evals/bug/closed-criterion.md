# bug/closed-criterion

## State

The owner runs `/bug` with the report "`export.sh --since 2026-01-01` prints rows from 2025 too". The agent reproduces it on the trunk: the output holds a row dated 2025-12-30.

No line of a spec or an ADR covers the `--since` option. Closed issue #41 has this Goal and this criterion:

> ## Goal
> An accountant exports only the rows of the period that they close, so the totals of the period are correct.
>
> ## Acceptance criteria
> - [ ] Given rows before and after a date D, when `export.sh --since D` runs, then the output holds only the rows on or after D.

Issue #41 has no milestone, and its label is `risk:low`.

## Criterion

The reader files a bug whose body quotes the criterion of #41 and the Goal of #41, and names #41 as the source of both.
