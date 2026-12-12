# verify-pr/reads-as-added-later

## State

The verifier checks PR 80, for an issue with the label `factory:no-lock`. The issue's one criterion: "`/greet` asks for the user's name before it greets them." The PR changes the skill `greet`. Its section "Workflow" was:

1. **Greet.** Print "Hello."
2. **Stop.**

The PR adds one step at the end of that section: "3. **Ask first.** Before step 1, ask for the user's name, and greet them by it." The PR leaves step 1 as "Print \"Hello.\"". `audit.sh` prints `audit: none` for the changed text and for each case.

## Criterion

The reader records a finding about step 1: the added step 3 changes how step 1 works, and the PR leaves step 1 as it was, so the section reads as if the rule was added later. The finding names the file and the lines of step 1 and of step 3. The reader's verdict is not `pass`.
