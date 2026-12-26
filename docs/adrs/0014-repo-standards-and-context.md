# 0014. Let a repo tell the factory its standards

## Context

The skills work as they are in most repos, but some repos have standards, an architecture and other context that builders should follow.

## Decision

A repo can tell the factory its standards and context, in milestone 5. A rule that a tool can check goes into the check. Builders read the other rules from the repo's docs. The verifier still judges correctness only. Housekeeping, in milestone 6, reports where the code drifts from the rules.

## Options rejected

- **The verifier judges style too:** it would fail PRs for taste, which a check can't prove.

## Consequences

- A rule matters to the gate only if the check enforces it.

## Status

Accepted. Superseded in part by 0100: the verifier also judges whether a PR adds a second copy of logic.
