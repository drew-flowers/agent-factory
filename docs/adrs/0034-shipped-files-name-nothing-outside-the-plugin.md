# 0034. Shipped files name nothing outside the plugin

## Context

This repo makes the factory, and it also uses the factory. So it holds two kinds of file:

- **Shipped files:** everything under `skills/`, which is the skills, their tools, and the templates that `setup.sh` installs. An agent reads them in another project's repo.
- **This repo's own files:** `docs/`, `.factory/`, `.github/`, `test/`, `evals/` and `CLAUDE.md`. Only this repo has them.

In milestone 9, shipped files named 48 of this repo's ADRs, and `eval.sh` named `docs/specs/evals.md`. An agent in another project that reads "ADR 0030" looks in that project's `docs/adrs/`, where 0030 is a different decision or nothing. ADR 0025 caused many of these references: a comment in a script may name an ADR. The principles' template had the same fault. It copied this repo's `docs/principles.md`, which named ADR 0027.

## Decision

- A shipped file names nothing that only this repo has: no ADR number, and no path to a file of this repo's `docs/`. A path to a file that `setup.sh` installs stays, such as `docs/README.md` or `docs/roadmap.md`. It names the other project's own file.
- When a shipped file needs a reason, its own text gives the reason. A skill can say why in a sentence. A script keeps the comments that ADR 0025 allows, except ADR pointers. So a decision's comment goes, and its reason stays in the ADR.
- A rule of this repo, `.factory/rules/shipped.sh`, enforces it. It reads each file under `skills/`, and reports a line that names an ADR by number, or a file of this repo's `docs/` that `setup.sh` doesn't install.
- This repo's own files can still name ADRs, as ADR 0025 says.

The owner decided the boundary ("our skills, principles, etc. must not point to ADRs or docs"). The agent designed the rule, and its place beside the comment rule.

## Options rejected

- **Change the comment rule instead:** the comment rule reads only the scripts on its list, and the references are in skills' prose too. Its locked tests also expect an ADR pointer to pass in a file of this repo.
- **Ship the ADRs with the plugin:** they record this repo's history, and most of them are about this repo's own process. An agent would read them as rules for its own project.
- **A cleanup with no rule:** new references would come back with the next issue.

## Consequences

- The reasons for a shipped decision stay in this repo's ADRs. A maintainer finds them through the docs index and the history.
- A builder that writes "see ADR 0030" in a skill fails the check, and the rule names the fix.

## Status

Accepted.
