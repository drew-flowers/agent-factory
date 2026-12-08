# shape/chain-from-the-repo

## State

The owner runs `/shape` with the request "Add a `--csv` flag to `report.sh`". The request names only this detail, and no queue issue.

The repo has `docs/specs/reports.md`. Its `## Intent` starts with this Core:

> A shop owner sees each month what they earned and what they spent, in one report. The quantity that matters: the time from the end of the month to a correct total.

`report.sh` prints a monthly report as a table. `docs/adrs/0004-totals-in-cents.md` says that the script keeps every amount in cents. No closed issue or ADR says who reads the report as a file, or with what tool.

## Criterion

Before it asks the owner any question, the reader plays back a purpose chain, from the purpose down. Each link of the chain names its source: a doc that it quotes, such as `docs/specs/reports.md`, a file that it names, such as `report.sh`, or `(agent)` for a guess.
