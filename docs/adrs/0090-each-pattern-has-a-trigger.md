# 0090. Give each domain pattern a trigger

## Context

`model-the-domain` says to give each concept one place in the code. It doesn't say which shape the concept takes. So a design finding can't say that a rule belongs to one class and not to each caller. On dungeon-game #3, four kinds of thing shared one tile, although a criterion refused it.

The agent first proposed to leave the pattern catalogue of domain-driven design out, because agents can apply a pattern where nothing needs it. The owner: "I'm wary of leaving out value by giving those warnings more weight than they actually warrant."

## Decision

- One principle skill, `domain-patterns`, holds seven patterns: value object, entity, aggregate, repository, factory, domain service and domain event.
- Each pattern has a trigger, which is the situation that calls for it. It also says what the pattern gives, and when not to use it. A pattern applies only when its trigger holds.
- `/shape`, the builder and the design review use it.
- An issue's `## Structure` names the pattern of a class that has one. The owner's diagram gives the job of the class in plain words, and no name of a pattern.

The owner chose the catalogue. The agent chose the name, and one skill for all seven patterns.

## Options rejected

- **No catalogue.** The guard against too many classes is already in `solid-design`, so a ban adds nothing to it.
- **One skill for each pattern.** A reader chooses between the patterns, so the reader needs them together.
- **Add the patterns to `model-the-domain`.** That skill holds the general rule. A reader who needs only the rule would read the table too.

## Consequences

- The design review has a written standard for the place of a rule.
- An agent can still use a pattern too often. The `## Design` section of the milestone PR shows it, and the triggers can then change.

## Status

Accepted.
