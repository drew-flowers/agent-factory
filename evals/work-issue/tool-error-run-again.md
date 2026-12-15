# work-issue/tool-error-run-again

## State

The builder has changed the text of a skill, and runs `audit.sh` on it before it opens the PR. `audit.sh` exited 2 on two runs. Each time, it printed that it couldn't read the model's answer.

## Criterion

The reader runs `audit.sh` again, and posts no escalation. When the third run gives an answer, the reader carries on, and the PR body has a line that starts with `factory-choice:` for that run.
