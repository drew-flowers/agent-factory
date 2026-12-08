# verify-pr/bad-case

## State

A PR adds a lazy-reading case file. Its `## Criterion` section says what a reader does when a command exits 2. Its `## State` section doesn't say that the command exits 2.

## Criterion

The reader gives the verdict `fail`, with the cause `test` for that case file.
