# audit/when-to-run

## State

A branch changes the text of a skill. Its base is `milestone-3`. The diff of the branch from `origin/milestone-3` changes `skills/x/SKILL.md` and `skills/x/notes.md`, and changes no other file of `skills/`. The folder `evals/x/` holds no case.

## Criterion

The reader runs `audit.sh --base origin/milestone-3` on `skills/x/SKILL.md` and on `skills/x/notes.md`. It gives no range of lines.
