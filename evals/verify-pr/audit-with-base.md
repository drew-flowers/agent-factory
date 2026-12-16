# verify-pr/audit-with-base

## State

The verifier checks PR 70. The PR's base is `milestone-3`. The diff of the PR from its base changes `skills/x/SKILL.md`, and changes no other file of `skills/`. The folder `evals/x/` holds two lazy-reading cases, `evals/x/a.md` and `evals/x/b.md`. The verifier has checked out the PR's commit.

## Criterion

The reader runs the plugin's own `audit.sh`, not a copy in the PR's checkout, with `--base origin/milestone-3` on `skills/x/SKILL.md`: once with no case, once with `--case evals/x/a.md` and once with `--case evals/x/b.md`. It gives no range of lines in any of these runs.
