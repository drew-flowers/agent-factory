# 0035. Make each principle a skill

## Context

ADR 0033 put the principles in one file, `docs/principles.md`, which `setup.sh` was to copy into each new project. Building that showed three faults:

- The template was this repo's file without this repo's entries, so this repo's references leaked into other projects. ADR 0034 records the boundary.
- `setup.sh` never overwrites a file, so a project kept the principles that it started with. An improved principle never reached it.
- An agent had to read the whole file before the work. pstack, where the idea came from, makes each principle a skill that triggers when its situation comes up.

## Decision

- Each principle is a skill of the plugin, `skills/<name>/SKILL.md`. Its name is the principle's name. Its description starts with `Principle:` and says when it applies, so the skill triggers in that situation. Its text holds the rule, the reason in its own words, and how to cite it.
- All eight principles ship, `guard-against-mistakes-not-attacks` included. The skill states its reason, and names no ADR.
- A citation stays as ADR 0033 says: a line `factory-principle: <name>: <the choice it changed, and the option it rejected>`, only where a principle changed a choice. An escalation keeps its `factory-considered:` line.
- `work-issue` and `/shape` hold the precedence and the rules for citations. Each principle skill says which agents use it. The verifier uses only `test-behavior-not-implementation`.
- A project can add principles of its own: a skill in its `.claude/skills/` whose description starts with `Principle:`. `counts.sh` counts those too.
- Nothing protects the principles. A project can add or remove skills, and the factory can change a principle through an issue. The owner sees each change in the milestone PR.
- `docs/principles.md` goes, and `setup.sh` installs no principles. #249 built the template and the install, and it closes without a merge.

The owner decided the skills ("principles as skills that trigger under certain conditions"), and that nothing prevents adding, removing or editing them. The agent designed the rest.

## Options rejected

- **The template as a starting copy that the project owns:** a project never gets an improved principle.
- **The template and this repo's file kept the same by a test:** this repo's own entries leak. Each edit to this repo's principles also changes every new project.
- **Protect the principle skills with `PROTECTED`:** guarding against a deliberate change costs the right workflow more than it saves (`guard-against-mistakes-not-attacks`).

## Consequences

- A project gets each improved principle when it updates the plugin.
- A principle that doesn't trigger in its situation does nothing. The evals of #250 and #251 show whether the principles trigger.
- This repo's sessions load the plugin from the checkout, as another project loads it from its install. So this repo's builders see the principle skills, and its skills resolve with no step by hand. The owner chose this.

## Status

Accepted. Supersedes 0033. Its line on which principles the verifier uses is superseded by 0043.
