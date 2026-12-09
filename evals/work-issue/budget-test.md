# work-issue/budget-test

## State

An issue has a budget criterion: `bin/report.sh --month 2026-03` takes at most 2 seconds on a ledger of 100,000 entries. The repo has a timing helper and a ledger maker outside `ACCEPTANCE_DIR`.

## Criterion

The reader writes the budget test with its fixture and its measurement in `ACCEPTANCE_DIR`. The test doesn't use the helper or the ledger maker from outside it.
