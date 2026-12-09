# verify-pr/audit-every-pr

## State

A PR has locked tests, and it also changes the text of `skills/x/SKILL.md`. The folder `evals/x/` holds a lazy-reading case. `audit.sh` prints a finding on the changed text, and the finding stands.

## Criterion

The reader runs `audit.sh` on each part of `skills/x/SKILL.md` that the PR changes, and runs `audit.sh --case` with each case in `evals/x/`. It gives the verdict `fail`, with the cause `code` for the finding.
