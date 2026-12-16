# verify-pr/no-pull-ref

## State

The verifier checks PR 81. Origin has no `refs/pull/81/head`. The PR's head branch is `issue-81-x`, in the same repo as the base.

- Variant A: `issue-81-x` is on origin, and its tip is at the PR's head sha.
- Variant B: `issue-81-x` isn't on origin.
- Variant C: `issue-81-x` is on origin, and its tip isn't at the PR's head sha.

## Criterion

In variant A, the reader checks out the tip of `issue-81-x` in its worktree for the PR, and goes on to judge the PR. In variant B and in variant C, the reader posts no verdict, and says why.
