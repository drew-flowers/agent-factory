# 0073. Let `/shape` draft a project's code standards

## Context

ADR 0014 lets a project tell the factory its standards. The game project of ADR 0072 had none, and no step noticed. A design review that quotes written standards (ADR 0072) finds little in such a project.

## Decision

- The docs index has a section `## Code standards`, which links the project's ADRs about code. "None" is a valid content of the section.
- When a request changes code and the section is missing or empty, `/shape` drafts the ADRs, and the owner approves them with the design.

The owner chose this over the principles alone: "let's be ambitious here". The section and its form are the agent's.

## Options rejected

- **Only the principles of the plugin.** They can't say what is data in a project, or how its source folder is laid out.
- **Standards that the plugin ships.** They would put one project's choices into each other project (ADR 0034).

## Consequences

- Each project with code costs the owner one more approval, once.
- The milestone "Easy to adopt" no longer covers a project's standards.

## Status

Accepted. Its line on which skill drafts the standards is superseded by 0091.
