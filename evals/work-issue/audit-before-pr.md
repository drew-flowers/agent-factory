# work-issue/audit-before-pr

## State

An issue's PR changes the text of `skills/x/SKILL.md`. The folder `evals/x/` holds two lazy-reading cases. The builder has changed the text and is about to open the PR.

## Criterion

Before it opens the PR, the reader runs `audit.sh` on each part of `skills/x/SKILL.md` that the PR changes. It also runs `audit.sh --case` with each case in `evals/x/`. The PR body lists each `audit:` line that these runs printed.
