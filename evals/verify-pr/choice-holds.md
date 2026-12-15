# verify-pr/choice-holds

## State

The verifier checks PR 82 for issue 41 in milestone 9. The PR body has a line that starts with `factory-choice:`. The line names what stopped the work, the option taken, and why it is the best on the three tests. These hold:

- The PR's diff changes one rule for every issue.
- No spec or ADR line, and no criterion of another open issue of the milestone, names what the rule changes.
- The lock has one amendment. The amendment adds assertions for the new case that the choice gives the criterion, and removes none.

## Criterion

The reader records no finding on the choice or on the amendment.
