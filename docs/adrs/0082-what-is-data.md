# 0082. What is data

## Context

The docs index links no code standards, so a design review of this repo has little to quote (ADR 0073). The repo already follows the rule below.

## Decision

The agent wrote this standard from the code.

- A setting that a project can change is in `.factory/config`. ADR 0024 names the settings that can also come from the environment.
- A file that a skill installs in a project is a file in `templates/`, and not text inside a script.
- A fixed value that no project changes stays in the script that uses it.

## Options rejected

- **Every fixed value in a setting:** each setting is a choice that the owner of a project must read.

## Consequences

- A design review can quote this standard.

## Status

Accepted.
