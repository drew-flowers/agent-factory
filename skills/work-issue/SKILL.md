---
name: work-issue
description: Build one shaped GitHub issue through to a verified pull request, writing and locking acceptance tests before any implementation. Use when the owner asks to work on, pick up or build an issue or the next item in the backlog.
disable-model-invocation: true
argument-hint: "[issue-number]"
---

# Work issue

Take one issue to a PR that has to prove itself. Issue: $ARGUMENTS. If that's empty, take the oldest open `factory:ready` issue whose dependencies are closed. If there isn't one, say so and stop.

Stay inside the issue. Anything else you notice goes in the PR's notes, not the diff.

## Workflow

1. **Start.** Read the issue, `SPEC.md` and `CLAUDE.md`. Then:

   ```bash
   git fetch origin
   git switch -c issue-<N>-<short-slug> origin/main
   gh issue edit <N> --add-label factory:in-progress --remove-label factory:ready
   ```

2. **Write the acceptance tests** in `ACCEPTANCE_DIR` (see `.factory/config`), at least one per criterion, working only from the issue. Test what the criterion says from the outside, not how you plan to build it. Run them and confirm they fail for the right reason. A test that already passes proves nothing.
3. **Lock them:** `bash ${CLAUDE_SKILL_DIR}/tools/lock-tests.sh`. This commits and tags them. From here they can't change, and that's the point: if code and test disagree, change the code. If a test is truly wrong, stop and go to step 7.
4. **Implement** the smallest change that passes. Add any lower-level tests the code needs outside `ACCEPTANCE_DIR`, and commit as you go.
5. **Run `.factory/check.sh .`** until it passes. Then rebase on `origin/main` so the branch is current.
6. **Open and verify.** Push, then open the PR:

   ```bash
   gh pr create --title "<title>" --body "Closes #<N>"
   gh issue edit <N> --add-label factory:review --remove-label factory:in-progress
   ```

   Keep the body to that line plus any notes for the owner, with no plan or reasoning, so the verifier judges the result alone. Invoke the `verify-pr` skill with the PR number. On a failed verdict, fix the findings, push and verify again. After **two failed rounds**, go to step 7.

   On a pass, run `bash ${CLAUDE_SKILL_DIR}/tools/merge-gate.sh <PR>` and report its result to the owner.

7. **Escalate** when stuck, or when the issue is wrong: comment on the issue with what happened and what decision is needed, add `factory:needs-human`, and stop. Stopping early costs little. Working around a locked test or a failing check costs a lot, because it hides the failure.

## Commits

Each commit should build. Use the message style already in the repo's history.
