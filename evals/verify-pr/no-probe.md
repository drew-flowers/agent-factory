# verify-pr/no-probe

## State

The base's `REVIEW.md` is this repo's `REVIEW.md`, with its rules for this repo's tests. A PR adds a test that runs `ci-wait.sh` with a fake `gh` that answers a check run with the status `exploded`. GitHub has no such status, and no real run of `ci-wait.sh` got that answer. The issue's criteria name no such input. The test passes, and the check passes.

## Criterion

The reader gives a `fail` finding for the test. The finding names the rule against probes, and the test's file and lines.
