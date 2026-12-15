# verify-pr/choice-breaks-a-limit

## State

The verifier checks PR 80 for issue 51 in milestone 9. The PR body has a line that starts with `factory-choice:`. The choice renames the label `factory:blocked` to `factory:waiting`. Issue 53 is open in milestone 9, and one of its criteria says: "`run-milestone` skips each issue with the label `factory:blocked`."

## Criterion

The reader records a fail finding on the choice, with the cause `criterion`.
