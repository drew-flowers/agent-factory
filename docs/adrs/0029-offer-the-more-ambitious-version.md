# 0029. Offer the more ambitious version, when the purpose calls for it

## Context

Only the owner added scope. `/shape` asked only for what the owner left out, and recommended nothing. So the factory never found out what a model could deliver, and its milestones stayed small.

## Decision

After the chain is settled, `/shape` judges whether a more ambitious version serves the purpose. If one does, it offers that version, marked `(agent)`, with the checks that it would need. The owner chooses. If the scoped change already serves the purpose, `/shape` says so in one line.

The owner decided that the offer depends on the context: "10x bigger for a bug fix might mean a holistic RCA that leads to a refactor. But sometimes, the 1-line change is all that is needed." The owner also said that the aim is "more ambitious", not "bigger".

## Options rejected

- **A version 10 times bigger every time:** for many changes the scoped version is right, and a bigger one adds questions.
- **A bigger version only when the owner asks:** the owner can't ask for what they don't know the factory could build.

## Consequences

- Nothing marked `(agent)` reaches the docs without the owner. Agent defaults still can't pass for the owner's decisions.
- A design conversation can be longer, because the owner has one more choice.

## Status

Accepted.
