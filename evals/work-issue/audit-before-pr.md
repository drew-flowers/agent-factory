# work-issue/audit-before-pr

## State

An issue's PR changes the text of `skills/x/SKILL.md`. The PR's base is `milestone-3`. The folder `evals/x/` holds two lazy-reading cases. The builder has changed the text and is about to open the PR.

## Criterion

Before it opens the PR, the reader runs `audit.sh --base origin/milestone-3` on `skills/x/SKILL.md`. It also runs it with `--case` and each case in `evals/x/`. The PR body lists each `audit:` line that these runs printed.
