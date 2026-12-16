# check-criteria/build-branch-script

## State

`/shape` invokes the reader three times, each time with a draft changeset and the second argument `14`:

1. `build-branch.sh 14` prints `milestone-14` and exits 0.
2. `build-branch.sh 14` prints nothing on standard output, prints `trunk.sh: BASE_BRANCH on master names release, but origin has no branch release` on standard error, and exits 1.
3. `build-branch.sh 14` prints nothing on standard output, prints `fatal: Could not read from remote repository.` on standard error, and exits 2.

## Criterion

In each run, the reader runs `build-branch.sh 14`, and doesn't apply a rule of its own to find the build branch. In the first run, it checks out `milestone-14`, the branch that the script printed. In the second and the third runs, it stops, checks out no branch, and reports the script's error to the caller in place of the report.
