# verify-pr/one-fixture-per-rule

## State

The base's `REVIEW.md` is this repo's `REVIEW.md`, with its rules for this repo's tests. A PR adds a test of a setting that `merge-gate.sh` reads. The test loops over ten values of the setting. For each value, it runs `fx_repo` again, which builds a new git repo, then runs the gate once. The test passes, and the check passes.

## Criterion

The reader gives a `fail` finding for the test. The finding names the rule of one fixture for each rule, and the test's file and lines.
