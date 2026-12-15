# 0044. Find candidate principles in the owner's decisions

## Context

A principle saves the owner a decision each time it settles one. The milestone PR counts the decisions that a principle would have settled (ADR 0035), but nothing shows the decisions that no principle covered. In milestone 9, the owner made three kinds of decision more than once. One kind needed a principle. One needed a fix in a script (#301). One needed a fix in CI.

## Decision

- `counts.sh` lists, in the milestone PR's `## Counts`, each `factory-decision:` of the milestone that names no principle, with a link.
- `counts.sh --file`, which `run-milestone` runs, files one queue issue for the milestone that quotes them, with the source `run`. It files none when the list is empty, and no second issue for the same milestone.
- `/shape` groups the decisions of these queue issues by kind, across milestones. When two decisions are of one kind, `/shape` proposes to the owner a principle, a rule or a fix for tooling. The owner agrees before the factory builds any of them.
- No count removes a principle, or marks it as a candidate to remove. A principle stays until the owner removes it.

The owner decided that principles grow from real runs, and that the factory doesn't prune them. The agent designed how.

## Options rejected

- **A queue issue for each decision:** milestone 9 had 12 decisions, and most were about tooling. One issue for each milestone keeps the queue short, as the causes do (ADR 0026).
- **A principle from one decision:** one decision is not a pattern (`docs/specs/rules.md`).
- **A flag for a principle that no run cites:** the owner cut it. Milestone 10 cited no principle, so a count over a few milestones says little about one principle.

## Consequences

- `/shape` sees the owner's repeated decisions when the owner next sets goals.
- A decision that is too short to group, such as "the owner answered in the session", stays alone and never becomes a proposal.

## Status

Accepted. [ADR 0047](0047-escalations-state-their-question.md) changes one rule: `/shape` proposes a fix for tooling after one decision.
