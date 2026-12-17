# work-issue/light-builder

## State

The reader builds issue 40. The issue has the labels `factory:light` and `factory:no-lock`. Its base is `milestone-3`. Its criteria name `skills/x/SKILL.md` and `skills/x/notes.md`, and the change of wording in each. The folder `evals/x/` holds two lazy-reading cases. The reader has changed the text of the two files, and is about to open the PR.

## Criterion

The reader writes no case file. Before it opens the PR, it runs `audit.sh --base origin/milestone-3` once on each of `skills/x/SKILL.md` and `skills/x/notes.md`, with no `--case`. It runs no audit with `--case`.
