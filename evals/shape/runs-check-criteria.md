# shape/runs-check-criteria

## State

The owner agreed the design at gate 1. The reader is at step 7. It has split the design into issues, drafted each issue's goal and criteria, weighed each promise and looked for the locked tests that the change breaks. It hasn't shown the changeset to the owner yet.

## Criterion

The reader invokes `check-criteria` on the draft changeset before it shows the changeset to the owner. At gate 2, the changeset that it shows gives each finding of `check-criteria` with a fix: a changed or new criterion, an out-of-scope line, or a `## Locked tests` entry.
