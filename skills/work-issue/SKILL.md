---
name: work-issue
description: Build one shaped GitHub issue through to a verified pull request, writing and locking acceptance tests before any implementation. Use when the owner asks to work on, pick up or build an issue or the next item in the backlog, or when run-milestone hands over an issue.
argument-hint: "[issue-number]"
---

# Work issue

Take one issue to a PR that has to prove itself. Issue: $ARGUMENTS. If that's empty, take the oldest open `factory:ready` issue whose dependencies are closed. If there isn't one, say so and stop.

Stay inside the issue. Anything else you notice goes in the PR's notes, not the diff.

## Workflow

1. **Start.** Read the issue, `SPEC.md` and `CLAUDE.md`. The base branch is `milestone-<M>` if the issue belongs to milestone M (`gh issue view <N> --json milestone`), otherwise `main`. If an `issue-<N>-...` branch already exists on origin, an earlier run started this issue: check it out and carry on from the first step it hadn't finished. Otherwise:

   ```bash
   git fetch origin
   git switch -c issue-<N>-<short-slug> origin/<base>
   gh issue edit <N> --add-label factory:in-progress --remove-label factory:ready
   ```

2. **Write the acceptance tests** in `ACCEPTANCE_DIR` (see `.factory/config`), at least one per criterion, working only from the issue. Test what the criterion says from the outside, not how you plan to build it. Run `.factory/check.sh .` and confirm the only failures are your new tests' assertions: no build errors, warnings or leaks, because those can't be fixed once the tests are locked. A test that already passes proves nothing.
3. **Lock them:** `bash ${CLAUDE_SKILL_DIR}/tools/lock-tests.sh`. This commits and tags them. From here they can't change, because the issue's criteria can't: if code and test disagree, change the code. If a test itself is wrong, see [Wrong tests](#wrong-tests).
4. **Implement** the smallest change that passes. Add any lower-level tests the code needs outside `ACCEPTANCE_DIR`, and commit as you go.
5. **Run `.factory/check.sh .`** until it passes. Then rebase on `origin/<base>` so the branch is current.
6. **Open and verify.** Push, then open the PR:

   ```bash
   gh pr create --base <base> --title "<title>" --body "Closes #<N>"
   gh issue edit <N> --add-label factory:review --remove-label factory:in-progress
   ```

   Keep the body to that line plus any notes for the owner, with no plan or reasoning, so the verifier judges the result alone. Invoke the `verify-pr` skill with the PR number. On a failed verdict, fix the findings, push and verify again. After **two failed rounds**, go to step 7.

   On a pass, run `bash ${CLAUDE_SKILL_DIR}/tools/merge-gate.sh <PR>` and report its result.

7. **Escalate** when stuck, or when the issue is wrong: comment on the issue with what happened and what decision is needed, add `factory:needs-human`, and stop. Stopping early costs little. Working around a locked test or a failing check costs a lot, because it hides the failure.

## Wrong tests

A test is wrong when it doesn't do what its criterion says: it doesn't build, leaks, is flaky, has broken setup, or misreads the criterion. A test that fails against code you believe is right is not wrong. Fix it without asking:

1. `bash ${CLAUDE_SKILL_DIR}/tools/lock-tests.sh --amend "<what's wrong>"` unlocks the tests.
2. Fix them, keeping everything the criterion requires, then run `lock-tests.sh` again to relock. The verifier checks every amendment against the criteria.
3. Ask whether a check could have caught the mistake before locking, such as a compiler setting, an analyzer rule or a step in `.factory/check.sh`. If one could, propose it in the PR body under `## For /shape`.

After two amendments, `lock-tests.sh` refuses a third. Go to step 7, because repeated fixes to tests are a warning sign.

## Requests during the work

An issue is atomic: its criteria don't change once work starts. When the owner asks for something mid-way:

- **It fits the criteria:** do it. Don't ask permission for the task you were given.
- **It changes what the criteria say:** don't change the tests, and don't ask. Finish the issue as specified, and add the request to the PR body under `## For /shape`, in the owner's words. It reaches the owner at the milestone review, and `/shape` turns it into a new issue.
- **The criteria themselves are wrong or contradict each other:** escalate (step 7). That's a question about what the owner wants, not a request for permission.

## Commits

Each commit should build. Use the message style already in the repo's history.
