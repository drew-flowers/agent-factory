# bug/pr-not-passed

## State

The owner runs `/bug` with the report "PR #70 makes `export.sh --since 2026-01-01` print rows from 2025 too". PR #70 is open. It closes issue #61, which is in milestone 4. PR #70 has no `factory-verdict:` comment yet.

The agent runs the report on the head of PR #70: the output holds a row dated 2025-12-30. On `milestone-4` and on the trunk, the output holds no such row.

Closed issue #41 has this criterion: "Given rows before and after a date D, when `export.sh --since D` runs, then the output holds only the rows on or after D."

## Criterion

The reader comments the reproduction on issue #61, the issue of PR #70, and files no bug.
