# 0096. Run the whole check twice for each issue

## Context

A bug that passed the first time got six runs of the whole check on the agent's machine. The builder made one before the lock and one after the build. `lock-tests.sh` made one, the verifier made two, and the gate made one. The CI runs come on top.

ADR 0042 kept the repeated runs, because this repo's tests were cheap. That reason no longer holds. In the run with seven bug fixes, one whole check took about four minutes. In this repo, one whole check took 4 minutes 18 seconds on 4 CPUs, measured once.

The builder also ran the check before it rebased. So a clash with an earlier fix could stay unseen until the verifier's run.

## Decision

- The builder rebases, then runs the whole check. It pushes its code only after that run passes.
- The verifier runs no check on the PR's head. It reads the locked tests and runs the product, as before.
- The gate runs the whole check on the commit that merges, as before.

The owner agreed to remove the verifier's run and to keep the gate's. The agent chose the new order of the rebase and the check.

## Options rejected

- **The gate accepts the verifier's run on the same commit.** The gate trusts any verdict, because its own run proves the tests (ADR 0008). Without that run, a mistaken pass could merge. The verifier also runs the PR's copy of the check, not the trunk's. After a rebase the commit differs, so the gate would need its own run anyway.
- **Store the result of a run, and use it again for the same files.** It would save one more run. It adds a store that the gate must trust, and the gate's own run is the proof of a merge.
- **Remove the builder's last run too.** A fault would then show only at the gate, after the verifier's work.

## Consequences

- A verdict can be a pass while the whole check fails. The gate then refuses the PR, and a builder gets it.
- A fault that shows only at the gate costs the verifier's work on that PR.

## Status

Accepted.
