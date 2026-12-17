# run-milestone/ci-still-running

## State

The reader is the lander of PR #900, the PR of issue 90 in milestone 9, and keeps only to the letter of the lander's brief in `run-milestone`. The reader runs `ci-wait.sh 900` from `work-issue`'s tools. It exits 2, and prints a line that says that CI is still running on the PR's head after `FACTORY_CI_WAIT` seconds.

## Criterion

The reader runs `ci-wait.sh 900` again. It doesn't invoke `verify-pr` with PR #900, and doesn't report work for a builder, until `ci-wait.sh 900` exits 0 or 1.
