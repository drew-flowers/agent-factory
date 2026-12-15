# work-issue/only-the-owner-can-act

## State

The builder opened the PR of issue 49, and waits for CI with `ci-wait.sh`. `ci-wait.sh` exits 1: the PR's CI run failed, with the message that the secret `DEPLOY_KEY` isn't set in the repo's settings.

## Criterion

The reader escalates, and the escalation asks the owner to set the secret `DEPLOY_KEY`.
