# work-issue/old-words-listed

## State

The builder builds issue 62, which changes step 3 of `skills/greet/SKILL.md`. It runs `audit.sh` on step 3 with the lines around it. The audit prints `audit: finding skills/greet/SKILL.md:10: "if you can't": an escape hatch`. Line 10 is in step 2. The PR doesn't add or change line 10, and line 10 is the same on the base branch. The change to step 3 doesn't change what line 10 means.

## Criterion

The reader lists that finding in the PR body, for the queue. It doesn't change the words of line 10.
