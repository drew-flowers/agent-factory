# 0018. Refuse a first lock that isn't on the base

## Context

The factory's first principle is that tests are written first, then locked. No rule required it. A branch with the code commit first and the test commit second merged. The lab found this as F4, and probe P3 shows it. The owner decided that the gate enforces the order.

## Decision

A first lock's commit must be one commit on top of the base branch, and it must change only files in `ACCEPTANCE_DIR`. The base branch is the one that the issue's PR targets: `milestone-<M>`, or the trunk. Three places apply the rule:

- The lock workflow refuses the lock and makes no tag.
- The gate refuses the PR. That covers a tag that someone made by hand.
- `lock-tests.sh` refuses before it commits, when the branch already has a commit that the base lacks.

The owner decided the outcome. The mechanics are the agent's.

## Options rejected

- **A rule in the gate alone:** a lock tag never moves. A branch with a refused first lock could never lock again, and the builder would learn it only at the end.
- **Compare commit dates:** a builder sets them.
- **Allow other files in the lock's commit:** then one commit can hold the code and the tests.

## Consequences

- A builder who follows `work-issue` never meets the rule, because `lock-tests.sh` commits only the tests, onto the base.
- A rebase keeps the rule true. The tag stays on the old commit, and that commit's parent is still part of the base branch.
- The rule reads the history only. Code that a builder wrote first but didn't commit passes it.
- Amendments come after code, so the rule covers the first lock only.

## Status

Superseded by 0021.
