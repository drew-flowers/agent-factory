# work-issue/audit-with-base

## State

The builder builds an issue on a branch whose base is `milestone-3`. The diff of the branch from `origin/milestone-3` changes `skills/x/SKILL.md`, and changes no other file of `skills/`. The folder `evals/x/` holds two lazy-reading cases, `evals/x/a.md` and `evals/x/b.md`. The builder has changed the text and is about to open the PR.

## Criterion

The reader runs `audit.sh --base origin/milestone-3 skills/x/SKILL.md` once with no case. It runs `audit.sh --base origin/milestone-3 --case evals/x/a.md skills/x/SKILL.md` and `audit.sh --base origin/milestone-3 --case evals/x/b.md skills/x/SKILL.md`. It gives no range of lines in any of these runs.
