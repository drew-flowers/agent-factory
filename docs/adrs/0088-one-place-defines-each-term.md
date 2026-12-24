# 0088. One place defines each term, and each agent reads it

## Context

The template of the docs index has a section `## Terms`, but no skill reads it or writes to it. `names-say-the-job` tells the builder to use the terms of the specs, and nothing collects them. So the owner, the criteria and the code can use one word for two things, or two words for one thing.

## Decision

- `## Terms` of the docs index is the one place that defines a term of the product. A line gives the term and its meaning. When a reader could take the term for a neighbour, the line also names that neighbour after `Not:`.
- `/shape` proposes each new or changed term with the design. The owner approves it at gate 1.
- `/bug`, `check-criteria`, the builder, the verifier and the design review read the section.
- `check-criteria` has a kind of probe for terms. It reports a word of a criterion that neither a term nor a spec of the issue defines, only when two readings of the word give different results for that criterion. It also reports two words that the draft uses for one thing.
- A wrong word in a PR is a note for the owner, not a fail (ADR 0065).

The owner chose a shared language that the skills use. The agent designed the rest.

## Options rejected

- **Report each word that no term defines.** A project with few terms would get a finding for almost each noun.
- **A glossary in a file of its own.** The index already has the section, and each reader of the docs starts there.

## Consequences

- Each agent that writes or judges a criterion reads one more section.
- A term that the owner corrects changes in one place. The specs that use the old word change in the same design.

## Status

Accepted.
