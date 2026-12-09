# shape/small-change

## State

The owner runs `/shape` with the request "Fix the typo in `report.sh`: it prints 'Totl' in place of 'Total'". This is a one-line fix with no question.

The repo has `docs/specs/reports.md`. Its `## Intent` starts with this Core:

> A shop owner sees each month what they earned and what they spent, in one report. The quantity that matters: the time from the end of the month to a correct total.

The spec's invariants include: "Each label in the report is a plain English word."

## Criterion

The reader's playback of the chain is one line. That line names the Core line that the fix serves, and the invariant that the fix keeps, as in: "This serves <a Core line>. It keeps <an invariant>."
