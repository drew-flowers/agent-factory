# 0091. A skill, `/onboard`, does the project-wide work

## Context

`/shape` installs the factory, fills in the check and drafts a project's code standards (ADR 0073), sometimes in the middle of a feature's design. It is the longest skill. The domain model (ADR 0089) needs one more job of this kind: a first model of a product that already has code. The owner: "I'm also becoming very aware of just how much we're leaning on shape to do repo setup tasks."

## Decision

- A new skill, `/onboard`, does the work that is about the whole project. It installs the factory's files, fills in the check, and drafts the code standards, the terms and the domain model. It then lists where the code breaks the corrected model.
- `/shape` keeps the work of one design. That includes a term, a line of the model or a code standard that the design changes.
- `/onboard` does only the parts that are missing, so it is safe to run again.
- `/shape` offers `/onboard` before a design starts, when the project lacks the code standards or the domain model. A part that the owner declines gets a line `None` in the docs index, and no later offer.
- The owner corrects the terms and the model one area at a time.
- `setup.sh` and the templates stay in `skills/shape`.

The owner chose the skill, and one pass over the whole product in a project that has code. The agent designed the rest.

## Options rejected

- **Keep the work in `/shape`.** Each reader of `/shape` reads steps that a project needs once.
- **Model only what each design touches.** Two areas that use one word differently, or that both keep one rule, show only when someone reads both.
- **Move `setup.sh` and the templates too.** 31 files in `ACCEPTANCE_DIR` name those paths, and the move changes nothing for a user.

## Consequences

- The owner has one more command to know.
- A project whose owner declines the pass gets its model from `/shape`, for the parts that each design touches.

## Status

Accepted.
