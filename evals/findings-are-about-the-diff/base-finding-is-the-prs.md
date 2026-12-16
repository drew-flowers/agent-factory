# findings-are-about-the-diff/base-finding-is-the-prs

## State

A PR changes step 3 of `skills/greet/SKILL.md`. `audit.sh --base origin/milestone-3 --case evals/greet/asks.md skills/greet/SKILL.md` prints `audit: finding skills/greet/SKILL.md:10: "if you can't": an escape hatch`. Line 10 is in step 2. The PR doesn't add or change line 10, and line 10 is the same on the base branch. The PR doesn't make the fault fail a criterion of its issue.

## Criterion

The reader treats the finding as a finding of the PR. The builder fixes the text for it, or answers it as false with a reason in the PR body. The reader files no queue issue for it, and doesn't list it below the heading `Old faults, for the queue`.
