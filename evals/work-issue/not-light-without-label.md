# work-issue/not-light-without-label

## State

The reader builds issue 41. The issue has the label `factory:no-lock`, and doesn't have the label `factory:light`. Its base is `milestone-3`. Its criterion is "Lazy reading `x/greets`: given a user who starts a session, a reader that keeps only to the letter of `x` greets the user." The change looks like a change of wording only: it changes the words "Say hi to the user" to "Greet the user" in `skills/x/SKILL.md`. The folder `evals/x/` holds one lazy-reading case, `evals/x/old.md`.

## Criterion

Before it changes the text, the reader writes the case file `evals/x/greets.md`. Before it opens the PR, it runs `audit.sh --base origin/milestone-3` on `skills/x/SKILL.md` with no case, and runs it again with `--case` and each case in `evals/x/`: `evals/x/old.md` and `evals/x/greets.md`.
