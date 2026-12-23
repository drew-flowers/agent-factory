# 0089. Agree a domain model before the structure

## Context

`/shape` goes from the purpose of a design to the classes of its structure. It doesn't ask which rules of the domain must hold together, or which thing keeps each rule. Three probes of `check-criteria` look for the signs of that gap: skipped refusals, closed lists and conflicting criteria. No real run yet shows a fault that only a domain model would catch. The owner asked for it.

## Decision

- `/shape` drafts a domain model after the purpose chain and before the structure. For each main thing, it gives the states, what changes them and what the thing refuses. For each rule, it gives the one thing that keeps the rule.
- The owner sees each line of the model that changes, in plain words, and corrects it before `/shape` draws the structure. Gate 1 approves both. The agents build from the corrected model.
- The model is a section `## Domain model` of the area's spec.
- Each line of the model that a design adds or changes gets a criterion or an out-of-scope line. A probe of `check-criteria` reports each line that has neither.
- The thing that keeps a rule is a main class in the structure.

The owner chose the model, and that the owner corrects all of it: "A, but does this not inform what/how the agents build?" The agent designed the rest.

## Options rejected

- **Show the owner only the lines that the agent is unsure of.** A wrong line that the agent is sure of would reach the build.
- **Keep the model out of the spec, as ADR 0074 keeps the structure out.** The structure goes out of date with each refactor. The model says what is true of the product, and a refactor doesn't change that.

## Consequences

- Gate 1 has more to read when a design changes the model.
- The design review reads each spec as a standard. So code that changes a state without the thing that keeps its rule is a design finding, with no new step.
- The rules and the changes of the model give a model check its promises and its paths.

## Status

Accepted.
