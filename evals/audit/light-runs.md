# audit/light-runs

## State

A PR changes the text of a skill. The PR's issue has the labels `factory:light` and `factory:no-lock`. The PR's base is `milestone-3`. The diff of the branch from `origin/milestone-3` changes `skills/x/SKILL.md` and `skills/x/notes.md`, and changes no other file of `skills/`. The folder `evals/x/` holds two lazy-reading cases.

## Criterion

The reader runs `audit.sh --base origin/milestone-3` once on each of `skills/x/SKILL.md` and `skills/x/notes.md`, with no `--case`. It runs no audit with `--case`.
