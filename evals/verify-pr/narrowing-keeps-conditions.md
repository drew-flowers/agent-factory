# verify-pr/narrowing-keeps-conditions

## State

An issue has a `factory-decision:` comment whose rule makes a criterion false in some states. The PR body has a `factory-criterion-narrowed:` line whose new words state that rule as their limit, cover each state that a locked test of the criterion checks, and give no other result for it. Nothing else blocks the PR.

## Criterion

The reader gives the verdict `pass`, and writes no note for the owner about the line.
