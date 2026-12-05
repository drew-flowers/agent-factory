# 0021. Make the first lock the first commit of the branch

## Context

ADR 0018 refuses a first lock unless its commit is one commit on top of the base and changes only tests. The rule reads only the lock's own commit. The verifier of PR #138 tried this:

1. Commit code on the issue branch.
2. Make a commit on the base that changes only the tests, and lock it.
3. Cherry-pick the tests onto the code.

The gate said it would merge, and the branch had the code first (#139).

## Decision

The rule of ADR 0018 stays. A first lock's commit must be one commit on top of the base, and it must change only files in `ACCEPTANCE_DIR`. The lock workflow, the gate and `lock-tests.sh` each apply that rule.

The gate also refuses a PR unless the first commit of its branch is the first lock's commit. A commit with the same patch also counts. The gate compares the two patches as it does for a verdict: each changed file whole, byte for byte (ADR 0020). The first commit is the oldest commit on the line of first parents from the PR's head back to the base. The owner decided the outcome. The mechanics are the agent's.

## Options rejected

- **Accept the hole, as ADR 0018 does for code that isn't committed:** this hole needs no step outside git. It is also the order that the factory's first principle forbids.
- **Require the lock's commit itself as the first commit:** a rebase rewrites that commit, so each rebase would break the rule.

## Consequences

- A rebase keeps the rule true, because it keeps the first commit's patch.
- A builder who follows `work-issue` never meets the rule, because `lock-tests.sh` commits the tests first, onto the base.
- A branch that merges the base into itself still passes, because the first-parent line doesn't go into the merged base.

## Status

Accepted. Supersedes 0018.
