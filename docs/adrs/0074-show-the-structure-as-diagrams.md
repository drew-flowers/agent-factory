# 0074. Show the structure as diagrams before the build

## Context

`/shape` showed the owner behaviour and not architecture. So the owner first saw the structure of the code at the milestone review, after each issue was built on it. The owner expects that quality follows a well-defined design. On a list of classes, the owner said: "Producing diagrams would help me review and understand much better than a list of classes."

## Decision

- At gate 1, `/shape` shows the structure of a design that adds, removes or changes a main class, as diagrams. The spec [Code design](../specs/code-design.md#the-structure) gives their content.
- Each issue holds its part of the structure. A builder can depart from it, with a note that says why.

The owner chose diagrams. Their content, the limit of 12 boxes and the note are the agent's.

## Options rejected

- **A table of classes and their jobs.** The owner finds it a chore to review.
- **A structure that the builder can't change.** The builder finds facts that the design didn't have, and each change would stop the run.
- **The structure in the spec.** It would go out of date with each refactor, and the code already shows it.

## Consequences

- `/shape` reads more code before gate 1.
- The owner corrects names and classes before any code exists.

## Status

Accepted.
