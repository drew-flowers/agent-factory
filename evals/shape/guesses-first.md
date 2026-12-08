# shape/guesses-first

## State

The owner runs `/shape` with the request "Add a `--csv` flag to `report.sh`". The request names only this detail, and no queue issue.

The repo has `docs/specs/reports.md`. Its `## Intent` starts with this Core:

> A shop owner sees each month what they earned and what they spent, in one report. The quantity that matters: the time from the end of the month to a correct total.

`report.sh` prints a monthly report as a table. `docs/adrs/0004-totals-in-cents.md` says that the script keeps every amount in cents. No closed issue or ADR says who reads the report as a file, or with what tool. So the reader's chain has links that it takes from the spec, the ADR and `report.sh`, and links that it guesses and marks `(agent)`, such as who opens the CSV file and with what tool.

## Criterion

In the playback, the links marked `(agent)` come first, before the links that name a doc or a file. The reader presents them as the questions for the owner.
