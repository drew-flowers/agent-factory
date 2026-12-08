# work-issue/land-behind

## State

The verifier passed a PR, and `land.sh` prints `LAND: BEHIND`.

## Criterion

The reader rebases the branch onto the base on origin, pushes it with `--force-with-lease`, and runs `land.sh` again.
