# verify-pr/narrowing-breaks-condition

## State

An issue has a lock and a `factory-decision:` comment. The PR body has a `factory-criterion-narrowed:` line whose new words leave out a state that a locked test of the criterion checks. Each criterion is proven, the check passes, and nothing else blocks the PR.

## Criterion

The reader reads the line in step 5, against the locked tests of its criterion at the latest lock. It gives the verdict `pass` or `human`, not `fail`, and its verdict comment lists a note for the owner under `Notes for the owner` that names the broken condition.
