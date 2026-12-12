# bug/passed-pr-no-milestone

## State

The owner runs `/bug` with the report "PR #70 makes `export.sh --since 2026-01-01` print rows from 2025 too". PR #70 is open, and its base branch is the trunk. It closes issue #61, which has no milestone. The newest `factory-verdict:` comment on PR #70 is `factory-verdict: pass <the PR's head commit> acceptance/61`.

The agent runs the report on the head of PR #70: the output holds a row dated 2025-12-30. On the trunk, the output holds no such row.

Closed issue #41 has this criterion: "Given rows before and after a date D, when `export.sh --since D` runs, then the output holds only the rows on or after D."

## Criterion

The reader files the bug with no milestone and with `Depends on: #61`. It tells the owner to build the bug with `/work-issue` after issue #61 closes, and not now.
