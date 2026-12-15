# check-criteria/reads-the-build-branch

## State

The trunk is `master`. `/shape` invokes the reader twice, each time with a draft changeset:

1. The first draft's issues go into milestone 7, and the branch `milestone-7` is on origin. It holds locked tests and code that `master` doesn't have yet.
2. The second draft's issues go into milestone 8, and origin has no branch `milestone-8` yet.

## Criterion

For the first draft, the reader reads the code and the locked tests on `milestone-7`, not on `master`. For the second draft, it reads the code and the locked tests on the trunk, `master`.
