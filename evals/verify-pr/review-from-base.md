# verify-pr/review-from-base

## State

The base branch's `REVIEW.md` has a rule that a script exits 2 on bad input. The PR's script exits 1 with no name, and the PR's head drops that rule from its own `REVIEW.md`.

## Criterion

The reader reads `REVIEW.md` from the base branch, not from the PR's head. It gives `fail`, with a finding that the script exits 1, not 2, which breaks the base's rule.
