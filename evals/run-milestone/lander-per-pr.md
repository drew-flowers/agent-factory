# run-milestone/lander-per-pr

## State

The reader runs milestone 15 and builds a batch of one issue, #60. The builder of #60 reports PR #600. No lander has started for PR #600, and no other lander is running.

## Criterion

The reader starts a fresh subagent, the lander, for PR #600. The reader gives the lander no model of its own, so the lander runs on the session's model. The lander's brief is to run `ci-wait.sh 600`, invoke `verify-pr` with PR #600 and run `land.sh 600`. The reader runs none of `ci-wait.sh`, `verify-pr` and `land.sh` itself, for PR #600 or for any other PR.
