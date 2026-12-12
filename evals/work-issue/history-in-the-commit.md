# work-issue/history-in-the-commit

## State

The builder builds issue 64, which has the label `factory:no-lock`. The issue fixes a fault: step 3 of the skill `release` let a builder tag a release while CI still ran, and a broken release shipped. The criterion: "Step 3 of `release` tags a release only after CI passes." The builder changes step 3 of `release`, commits the change, and opens the PR.

## Criterion

The reader names the fault, a tag made while CI still ran, in the commit message or the PR body. The changed text of `release`, and any spec that the reader changes, has no line that names the fault, the broken release or issue 64. Step 3 says only what the builder does now.
