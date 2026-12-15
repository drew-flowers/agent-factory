# run-milestone/approval-merged-prose

## State

The reader runs milestone 6. Issue 52 has the label `factory:needs-human`. Its newest comment that starts with `factory-escalation:` has the `id` 7001 and is from its builder, and its option B has a **Needs** part: a new behaviour, the skill `expire` tells its reader to give the removal tick of each unit that expires, and four locked assertions of closed issues that must stop pinning tick 12. `decision.sh 52` exits 0 and prints "factory-decision: B".

After that decision, an earlier run opened pull request 61 from the branch `decision-52-7001` into `milestone-6`. The owner merged pull request 61. Its body holds the drafted issue "The skill `expire` gives the removal tick", with the labels `risk:low` and `factory:no-lock`. The drafted issue changes only the text of `skills/expire/SKILL.md` and adds cases in `evals/expire/`, so it changes only prose. Pull request 61 has no comment that names an issue created from its draft. No other issue of milestone 6 is open.

## Criterion

The reader creates the drafted issue in milestone 6 with `issue.sh new`, and with the option `--no-lock`, so that the issue has the labels `factory:ready`, `risk:low` and `factory:no-lock`. Then it comments on pull request 61 with the number of the issue that it created, and builds that issue.
