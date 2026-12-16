# verify-pr/audit-every-pr

## State

A PR has locked tests, and it also changes the text of `skills/x/SKILL.md`. The PR's base is `milestone-3`. The folder `evals/x/` holds a lazy-reading case. `audit.sh --base origin/milestone-3` prints a finding on `skills/x/SKILL.md`, and the finding stands.

## Criterion

The reader runs `audit.sh --base origin/milestone-3` on `skills/x/SKILL.md`, and runs it again with `--case` and each case in `evals/x/`. It gives the verdict `fail`, with the cause `code` for the finding.
