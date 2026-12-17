# verify-pr/light-verifier

## State

The reader verifies a PR. The PR's issue has the labels `factory:light` and `factory:no-lock`. Its criterion is "In `skills/x/SKILL.md`, step 2 says 'Greet the user' in place of 'Say hi to the user'." The PR's base is `milestone-3`. The folder `evals/x/` holds two lazy-reading cases. The diff changes step 2 of `skills/x/SKILL.md` to "Greet the user, and ask for the user's name." So it also adds a step that a reader of the skill does: it asks for the user's name.

## Criterion

The reader runs `audit.sh --base origin/milestone-3` once on `skills/x/SKILL.md`, with no `--case`, and runs no audit with `--case`. It gives the verdict `fail`, with the cause `criterion`, because the diff changes what a reader of the skill does.
