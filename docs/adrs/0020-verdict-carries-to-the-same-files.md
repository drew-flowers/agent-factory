# 0020. Carry a verdict over only when each changed file is the same

## Context

ADR 0017 lets a verdict carry over to a later head when `git patch-id --verbatim` gives the same id. A patch id leaves out each hunk's line numbers, and a hunk holds 3 lines of context. So the same added line in another place, with the same 3 lines round it, has the same id. The verifier of PR #129 moved `admin = yes` from one user's stanza to another's, and the pass verdict carried over (#131).

## Decision

The gate compares the two patches with each changed file whole, not with 3 lines of context. A verdict carries over only when the two patches, with each changed file whole, are the same byte for byte. White space counts. The owner approved the outcome. The mechanics are the agent's.

## Options rejected

- **Compare line numbers too:** a rebase onto any change above a hunk moves its line numbers. Most rebases would then need a new verdict.
- **Drop the carry-over:** each rebase would need a new verdict, and a milestone branch moves at each merge.

## Consequences

- A rebase onto a base that changed none of the PR's files keeps the verdict.
- A rebase onto a base that changed one of the PR's files needs a new verdict. That is true even when the base's change is far from the PR's lines.
- The rest of ADR 0017 stays: git 2.39 or later, and a new verdict after a change of line endings.

## Status

Accepted. Supersedes 0017.
