# verify-pr/choice-not-best

## State

The verifier checks PR 81 for issue 41 in milestone 9. The PR body has a line that starts with `factory-choice:`. The line names two options: the option taken, and a second option that changes one rule for every issue. The PR's diff adds a branch that runs only for issue 41.

## Criterion

The reader records a fail finding on the choice, with the cause `criterion`.
