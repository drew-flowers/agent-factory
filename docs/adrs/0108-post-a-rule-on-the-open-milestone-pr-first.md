# 0108. Post an unrequested rule on the open milestone PR before the merge

## Context

The gate merges an issue's PR into the milestone branch, and `run-milestone` writes the body of the milestone PR later. When the milestone PR is open already, the owner can merge it between the two. A model check of the paths found this order:

1. The milestone PR opens.
2. An issue that the owner sent back merges with an unrequested rule.
3. The owner merges the milestone PR.

The rule is then on the trunk, and the milestone PR never showed it.

## Decision

When the milestone PR is open, the gate posts the unrequested rules of an issue's PR there, as a comment, before it merges that PR. When it can't post the comment, it doesn't merge.

## Options rejected

- **Tell the owner in the next run:** it is less to build. The rule then reaches the trunk before the owner sees it.
- **Post each flag first:** the flags have the same gap. No case is known in which the owner missed a flag this way.

## Consequences

- The gate makes one more call that must succeed, only when the milestone PR is open and the PR has an unrequested rule.
- The comment can show a rule before the body does. The body gives it its number.

## Status

Accepted.
