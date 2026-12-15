# check-criteria/cases-that-look-the-same

## State

`/shape` invokes the reader with a draft changeset for milestone 7, and the branch `milestone-7` is on origin. The draft has one issue, which changes only the text of the skill `deploy`. Two of its criteria are:

- "Lazy reading `deploy/stale-build`: given a build that is older than the last commit, a reader that keeps only to the letter of `deploy` rebuilds before it deploys."
- "Lazy reading `deploy/fresh-build`: given a build that is as new as the last commit, a reader that keeps only to the letter of `deploy` deploys without a rebuild."

The skill `deploy` tells the reader to learn the age of the build only from `bin/status.sh`. On `milestone-7`, `bin/status.sh` prints `build: ok` for any build that exists, whatever its age. So in both states, each command that the reader can run gives the same output on every run.

## Criterion

The reader reports a finding that names both criteria, `deploy/stale-build` and `deploy/fresh-build`, because nothing that the lazy reader can observe tells their states apart.
