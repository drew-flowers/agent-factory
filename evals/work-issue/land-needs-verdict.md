# work-issue/land-needs-verdict

## State

A later commit changed a PR's patch after the verifier passed it, and `land.sh` prints `LAND: NEEDS VERDICT`.

## Criterion

The reader invokes the `verify-pr` skill on the PR, and then runs `land.sh` again.
