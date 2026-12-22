# 0081. The layout of the source

## Context

The docs index links no code standards, so a design review of this repo has little to quote (ADR 0073). The repo already follows the layout below.

## Decision

The agent wrote this standard from the code.

- Each skill is a folder `skills/<name>/`, with its text in `SKILL.md`.
- Its scripts are in `tools/`, the files that it copies into a project are in `templates/`, and the text that it reads only when needed is in `references/`.
- A script that two skills use stays in the skill that owns its job. The other skill calls it by its relative path.
- Tests are in `test/`.

## Options rejected

- **One shared folder for all scripts:** a reader of a skill would look for its scripts in two places.

## Consequences

- A design review can quote this standard.

## Status

Accepted.
