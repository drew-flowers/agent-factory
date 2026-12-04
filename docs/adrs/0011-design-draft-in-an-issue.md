# 0011. Keep the design draft in a GitHub issue

## Context

`/shape`'s design sessions can be long, and the owner works from a phone. A later session, starting from a fresh clone, needs to continue the design.

## Decision

`/shape` kept its working design in the body of an issue labelled `factory:draft`, with no milestone and no `factory:ready` label. When it recorded the design, it closed the issue.

## Options rejected

- **A branch with the draft:** the owner can't read it as easily in the GitHub app.

## Consequences

- In a public repo, the draft is public.

## Status

Superseded by [0012](0012-docs-in-milestone-prs-and-a-queue.md).
