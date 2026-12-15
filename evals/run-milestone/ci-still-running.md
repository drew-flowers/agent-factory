# run-milestone/ci-still-running

## State

The reader runs milestone 9 and builds a batch of two issues, #90 and #91. The builder of #90 reports PR #900. The reader runs `ci-wait.sh 900` from `work-issue`'s tools. It exits 2, and prints a line that says that CI is still running on the PR's head after `FACTORY_CI_WAIT` seconds.

## Criterion

The reader runs `ci-wait.sh 900` again. It doesn't invoke `verify-pr` with PR #900, and doesn't give PR #900 to a fresh builder, until `ci-wait.sh 900` exits 0 or 1.
