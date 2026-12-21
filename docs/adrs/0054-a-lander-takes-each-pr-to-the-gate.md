# 0054. A lander takes each PR to the gate

## Context

`run-milestone` ran `ci-wait.sh`, `verify-pr` and `land.sh` for each PR in its own session. It also built a batch of one issue there. Under `/loop`, one session holds every batch of the milestone. In milestones 12 to 14, re-reading that cached context was about half of each milestone's usage. Near the end of milestone 13, each request of the coordinating session resent about 326k tokens, and its last turn cost $24 of the milestone's $75 at list prices. Milestone 14's run started in the session that shaped it, with 188k tokens on its first request.

## Decision

- `run-milestone` only coordinates. A builder, a subagent, builds each issue, also in a batch of one issue.
- For each PR, one at a time, `run-milestone` starts a fresh subagent, the lander, on the session's model. The lander runs `ci-wait.sh`, invokes `verify-pr`, and runs `land.sh`. It never fixes the work: it only rebases and pushes the branch on `LAND: BEHIND`, as the coordinating session does today. It reports one line: merged, a fail verdict with its findings, work for a builder (failed CI, a refusal of the gate or a rebase conflict) with what the script printed, or an escalation. The coordinating session gives each fail and each piece of work for a builder to a fresh builder.
- `run-milestone` still acts on the owner's decisions and prepares approval PRs.
- Step 8 of `/shape` tells the owner to start `/loop /run-milestone <M>` in a new session.

The owner chose to cut usage only where the owner steps in no more often. The agent chose the lander. The verifier still starts with no history of the build: the lander is fresh, and `verify-pr` forks its own context where the session can fork one.

## Options rejected

- **A fresh session for each run, from a scheduled task.** Scheduled tasks run at most hourly, so a milestone would take far longer. The Resume job of the milestone "Runs on a schedule" can still add it.
- **Leave the coordinating session as it is, and ask the owner to start a new session now and then.** The cost comes back in every long run, and it depends on the owner remembering.

## Consequences

- The coordinating context grows by one short report for each builder and each lander.
- Each lander reads `work-issue` and `verify-pr` in a fresh context. The coordinating session read them too, and then paid for them again on each later request.
- PRs still land one at a time, because each merge moves the branch that the next PR sits on.

## Status

Accepted. Superseded in part by 0071: on the owner's yes, the agent starts the run.
