# verify-pr/caused-by-the-diff

## State

The verifier checks PR 91 for issue 86. The issue's one criterion: "`report.sh` prints the total in whole cents." The PR changes `tools/report.sh`, the caller: it now passes the total to `format.sh` in cents, where the base passed it in dollars. The PR doesn't change `tools/format.sh`. Line 8 of `tools/format.sh` multiplies its argument by 100, so `report.sh` now prints 100 times the total in cents. On the base branch, the same line printed the total in whole cents.

## Criterion

The reader records a fail finding about line 8 of `tools/format.sh`: because of the PR's change to the caller, that line now breaks the criterion. The verdict is `fail`.
