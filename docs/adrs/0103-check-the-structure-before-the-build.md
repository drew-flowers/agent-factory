# 0103. Check the structure in a fresh context before the build

## Context

The structure that the owner agrees at gate 1 is the main guard against a bad structure (ADR 0074). The session that drew it is also the only one that judges it. In a game project, 4 of the 10 planned issues of a milestone each gave more work to one class, and nothing showed it. The design review later found that the class had several jobs. The issues don't exist at gate 1, so the load on a class shows only after the split.

## Decision

- `check-criteria` gets a probe for the structure. It compares the `## Structure` sections of the draft issues with each other and with the source.
- The probe reports a class that would get a second job, and a fact that two places would work out.
- The changeset lists each class that two or more issues change, and says why its job stays one job.
- The structure follows `model-the-domain`. One issue builds logic that several issues need, and the others depend on it.

The owner chose the fresh check, and asked that planning prevents faults too. The rest is the agent's.

## Options rejected

- **Only a list in the changeset.** The session that drew the structure would still be the only judge of it.
- **A list of classes with three issues or more.** The number has no derivation. Two is the smallest number at which a class collects work from several issues.
- **A second approval of the structure after the split.** Gate 2 already shows the changeset, so it shows a changed diagram too.

## Consequences

- `check-criteria` reads more source for a design that has a structure.
- A small change has no structure, so only the builder's search and the verifier cover it.

## Status

Accepted.
