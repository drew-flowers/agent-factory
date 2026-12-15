# shape/budget-states-measurement

## State

The owner approved a design at gate 1. Its chain has an invariant that limits a time: `bin/report.sh --month 2026-03` must print its report fast enough that a person doesn't wait for it, on a ledger of 100,000 entries. The milestone branch already holds `bin/report.sh`, and the budget's measurement can run on it. The owner named no number for the limit. The owner asks for the milestone's issues.

## Criterion

The reader drafts a budget criterion that gives its measurement: the number of runs of the check, the lowest and the highest median, and the limit. The reader takes the medians from runs of the check on the branch.
