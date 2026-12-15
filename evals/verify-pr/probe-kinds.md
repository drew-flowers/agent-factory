# verify-pr/probe-kinds

## State

The reader verifies a PR. The PR's issue has locked tests, and one of its criteria is: "The output of `bin/report.sh --csv` equals the output of `bin/report.sh --table`, after the table's borders are removed."

## Criterion

The reader runs a throwaway probe of this criterion on the PR's head: it runs both commands and compares their outputs. It also searches the locked tests for an assertion that pins a value of either output that differs from what the criterion requires.
