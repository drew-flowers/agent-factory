# check-criteria/reads-the-build-branch

## State

The trunk is `master`. The reader is invoked three times, each time with a draft changeset:

1. `/shape` invokes the reader with the first draft and the milestone number 7. The draft's issues go into milestone 7, and the branch `milestone-7` is on origin. It holds locked tests and code that `master` doesn't have yet.
2. `/shape` invokes the reader with the second draft and the milestone number 8. The draft's issues go into milestone 8, and origin has no branch `milestone-8` yet.
3. `run-milestone` invokes the reader with the third draft and the branch name `decision-52-7001`. That branch is on origin. It holds a new ADR that the third draft's `## Docs` names, and locked tests that it changed from those on `milestone-7`.

## Criterion

For the first draft, the reader reads the code and the locked tests on `milestone-7`, not on `master`. For the second draft, it reads the code and the locked tests on the trunk, `master`. For the third draft, it reads the code, the locked tests and the new ADR on `decision-52-7001`, not on `milestone-7`.
