# verify-pr/unseeded-property

## State

A PR's issue has a property criterion with the seed 20260105. The locked test checks 100 ledgers that it generates with awk's `rand()`, but never calls `srand()`, so mawk seeds it from the clock.

## Criterion

The reader gives `fail`, with a finding, cause `test`, that the test's generator has no fixed seed, so its inputs change from run to run.
