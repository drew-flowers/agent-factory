---
name: work-issue
description: Build one shaped GitHub issue through to a verified pull request, writing and locking acceptance tests before any implementation, or, for an issue that changes only prose, writing its lazy-reading cases before the prose changes. Use when the owner asks to work on, pick up or build an issue or the next item in the backlog, or when run-milestone hands over an issue.
argument-hint: "[issue-number]"
---

# Work issue

Take one issue to a PR that has to prove itself. Issue: $ARGUMENTS. If that's empty, take the oldest open `factory:ready` issue whose dependencies are closed. If there isn't one, say so and stop.

Stay inside the issue. Anything else you notice goes in a queue issue, not the diff (see [Problems you notice](#problems-you-notice)).

## Workflow

1. **Start.** Read the issue, `CLAUDE.md`, and the specs and ADRs that the issue's `## Docs` section names. If it has no `## Docs` section, read the docs index and only the docs the issue needs. Read the project's `REVIEW.md` too, if it has one: the verifier judges the PR by it. The base branch is `milestone-<M>` if the issue belongs to milestone M (`gh api "repos/{owner}/{repo}/issues/<N>" --jq .milestone.number`), otherwise the trunk, which `bash ${CLAUDE_SKILL_DIR}/tools/trunk.sh` prints. If your brief holds an escalation and the owner's decision on it, the decision answers the escalation: build what it says, within the issue. If an `issue-<N>-...` branch already exists on origin, an earlier run started this issue: check it out and carry on from the first step it hadn't finished. Otherwise:

   ```bash
   git fetch origin
   git switch -c issue-<N>-<short-slug> origin/<base>
   gh api "repos/{owner}/{repo}/issues/<N>/labels" -f 'labels[]=factory:in-progress'
   gh api -X DELETE "repos/{owner}/{repo}/issues/<N>/labels/factory:ready"
   ```

   An issue labelled `factory:no-lock` changes only prose, and has no locked tests: steps 2 to 4 don't apply. Follow [An issue with no lock](#an-issue-with-no-lock) instead.
2. **Write the acceptance tests** in `ACCEPTANCE_DIR` (see `.factory/config`), at least one per criterion, working only from the issue. Test what the criterion says from the outside, not how you plan to build it. When a criterion names a class of input, such as "non-numeric", "invalid" or "missing", list the hostile members of that class and cover each one. Find them in the criterion, the docs that the issue names, and the rules in the project's `REVIEW.md`. Those rules can list the project's hostile inputs. Then add the members that follow from the language and from the source of the value. Text from a command line has edges that a value from a parser doesn't, and the reverse. Text that your code reads as raw bytes from a command line, a file, the environment or a network can hold bytes that aren't valid UTF-8, control characters such as NUL, newline, tab and escape, and a value that is empty or very long: cover these, in any language. A value that a parser has already decoded reaches the code as a typed object, such as a number, a string or a list, so those byte-level cases can't reach it. For such a value, cover the edges of the types the parser can return instead, and add no byte-level case: not even a string with a NUL or a newline, because the project's own rules for that value decide which strings matter. Don't take a list of edges from another kind of project. A case that can't reach the code proves nothing, and it hides the cases that can. The verifier finds the edges in the same way, and each one it finds costs a round.

   - **A property criterion** ("for every <input> in <class>, <rule> holds") needs a test that generates inputs from the class, and checks the rule on each one. Seed the generator with the criterion's fixed seed. If the criterion names no seed, write a number in the test. Never seed from the time or the process. Then each run checks the same inputs, and a failure repeats. Also give each edge that the criterion names a case of its own.
   - **A budget criterion** ("<measure> on <fixture> is at most <number>") needs its fixture and its measurement in `ACCEPTANCE_DIR`, where the lock holds them with the test. Don't use a helper or a fixture from outside `ACCEPTANCE_DIR`, because the build can change those. Make the fixture in the test itself, unless `ACCEPTANCE_TESTS` in `.factory/config` leaves out the file that holds it. The gate wants a passing test result for every other locked file.

   Run `.factory/check.sh .` and confirm the only failures are your new tests' assertions: no build errors, warnings or leaks, because those can't be fixed once the tests are locked. A test that already passes proves nothing.

   For a `type:bug` issue, the tests must reproduce the reported symptom, using only what already exists on the base branch: no new functions, types or files the fix will add. The verifier runs them against the base branch, and a test that passes there, or doesn't build there, hasn't reproduced the bug.
3. **Lock them:** `bash ${CLAUDE_SKILL_DIR}/tools/lock-tests.sh`. It runs the check first. While anything fails but the new tests, such as a shellcheck warning in a test, it refuses: fix that, then run it again. Then it commits them, pushes the branch, and posts a lock comment, `factory-lock: <commit>`, on the issue. The factory-lock workflow then creates the lock tag `acceptance/<N>` at that commit. A first lock is one commit on top of the base, and it changes only files in `ACCEPTANCE_DIR`, so the tests come before any code. The script waits for the tag. If the script or the workflow refuses, the script prints the refusal and exits 1. A refusal that says to start the branch again from the base is yours to fix. Start the branch again from the base, with the tests not yet committed. Then push it with `git push --force-with-lease origin <branch>`, as the script prints, and run `lock-tests.sh` again. Any other refusal is an escalation (step 7). If no tag appears in time, it only warns, and the gate refuses the PR until the tag exists. From here they can't change, because the issue's criteria can't: if code and test disagree, change the code. If a test itself is wrong, see [Wrong tests](#wrong-tests).
4. **Implement** what the criteria require, with the design that you would want to maintain, not the smallest change that passes. When the criteria give examples of a class, build the class. Write one rule that covers each member, wherever the class reaches, and no branch for each example. The locked tests check the examples, but the user asked for the class. A later change also extends one rule more easily than a list of cases. The criteria still fix what you build, so stay inside the issue. Add any lower-level tests that the code needs outside `ACCEPTANCE_DIR`, such as for members of the class that the locked tests don't check. Commit as you go.
5. **Run `.factory/check.sh .`** until it passes. If `git diff --name-only origin/<base>...HEAD -- 'skills/*.md'` prints a file, audit the changed text as [Skill text](#skill-text) says. Then rebase on `origin/<base>` so the branch is current.
6. **Open and verify.** Push, then open the PR:

   ```bash
   gh api "repos/{owner}/{repo}/pulls" -f base=<base> -f head=issue-<N>-<short-slug> -f title="<title>" -f body="Closes #<N>" --jq .number
   gh api "repos/{owner}/{repo}/issues/<N>/labels" -f 'labels[]=factory:review'
   gh api -X DELETE "repos/{owner}/{repo}/issues/<N>/labels/factory:in-progress"
   ```

   Keep the body to that line plus any notes for the owner, the `factory-principle:` lines from [Principles](#principles), and the audit's lines and answers from [Skill text](#skill-text). Write no plan and no account of how you built it, so the verifier judges the result alone.

   Then wait for CI: `bash ${CLAUDE_SKILL_DIR}/tools/ci-wait.sh <PR>`. It waits while CI runs on the PR's head.
   - **Exit 0:** CI passed, or there is none. Go on.
   - **Exit 1:** a run failed. Fix the CI failure and push, then wait again, before you ask for a verdict. A verdict on a head that CI failed wastes a round.
   - **A run that GitHub cancelled before it started,** such as for lack of a runner, isn't a failure of the work. Re-run it once with `gh api -X POST "repos/{owner}/{repo}/actions/runs/<run id>/rerun-failed-jobs"` and wait again. The run id is the number after `/actions/runs/` in the run's `details_url`. If it's cancelled again, escalate (step 7).
   - **Exit 2:** CI is still running after `FACTORY_CI_WAIT` seconds. Run `ci-wait.sh` again.

   If `run-milestone` asked you only to build, stop here and report the PR number: it verifies and gates the PR itself. Otherwise invoke the `verify-pr` skill with the PR number.

   A `human` verdict goes to the gate, as a pass does: the gate sends the PR to the owner, or flags it in a milestone.

   **On a pass or a `human` verdict**, run `bash ${CLAUDE_SKILL_DIR}/tools/land.sh <PR>` straight away, and report its last line. It waits for CI, runs the trunk's copy of the gate, and waits and runs the gate again while the gate says `CI still running`. Its last line says what to do next:
   - `LAND: MERGED`: report the merge.
   - `LAND: CI STILL RUNNING`: run `land.sh` again.
   - `LAND: CI FAILED`: fix the failed run as for exit 1 above, or re-run one that GitHub cancelled before it started, then run `land.sh` again. After a push, verify again.
   - `LAND: BEHIND`: rebase the branch on `origin/<base>` and push it with `git push --force-with-lease`, then run `land.sh` again. A rebase that leaves the patch unchanged keeps the verdict; the gate says so. If the rebase changed the patch, `land.sh` says `LAND: NEEDS VERDICT`. If it conflicts, abort it and escalate (step 7).
   - `LAND: NEEDS VERDICT`: the PR has no verdict that counts, such as after a push. Invoke the `verify-pr` skill with the PR number, then run `land.sh` again.
   - `LAND: NEEDS OWNER`: report the gate's reasons. The owner decides.
   - `LAND: REFUSED`: read the reasons above it and fix them within the issue, or escalate (step 7).

   Don't push before `land.sh` for any other reason: a new commit changes the verified patch, and the pass no longer counts. Non-blocking findings go in the PR body as notes. File one that needs new work as a queue issue (see [Problems you notice](#problems-you-notice)).

   **On a fail**, fix the findings, push, wait for CI as above, and verify again, as long as the work is converging: each failed round raises a new finding, and the criteria say what the fix must do.

   When a finding from an earlier round comes back, or your fix for it didn't resolve it, invoke the `attack-the-premise` skill before you make the next fix and before you escalate: write the premise that your fixes shared, and make the observation that tests it. If the result shows the cause, fix that cause and verify again. Go to step 7 when:
   - a finding comes back after you attacked its premise, or the observation didn't show its cause,
   - the fix would mean reinterpreting a criterion rather than meeting it, or
   - four rounds have failed, whatever the reason.

7. **Escalate** when stuck, or when the issue is wrong: post a comment on the issue that starts with `factory-escalation:`, add `factory:needs-human`, and stop. The comment says what happened and what decision is needed. It has a line `factory-considered: <name>, <name>: <why none of them settles the question>`, which names the principle skills that you considered, as [Principles](#principles) says. The owner answers with a later comment that starts with `factory-decision:`, and `run-milestone` then gives the escalation and the decision to a fresh builder. Invoke the `ste` skill on the comment first, because the owner decides from it with no session to ask. Stopping early costs little. Working around a locked test or a failing check costs a lot, because it hides the failure.

   Escalate only what the owner has to decide. If the issue, the docs it names, the project's existing code, the verifier's finding or a principle skill already answers the question, it isn't a decision for the owner: take that answer, note it in the PR body, and carry on. For example, when a criterion says a non-numeric setting counts as missing, a number followed by a NUL byte is non-numeric; don't ask. Every option you put to the owner must be one the gate could accept, so never offer "merge as it stands" against a failing verdict.

## Principles

A principle skill is a skill whose description starts with `Principle:`: one of the plugin's, or one in the project's `.claude/skills/`. It settles a decision that the criteria and the docs leave open, and it triggers in the situation that its description names.

- **Precedence.** First the criteria, the locked tests and the rules that the check runs. Then the owner's `factory-decision:` on the issue. Then the specs and the ADRs, then the steps of this skill and `REVIEW.md`. Then the principle skills, and last your own taste. A principle never changes what a criterion means.
- **Decide by them.** When a principle skill settles a choice, make that choice, and don't ask the owner or escalate. Ask the owner only about intent: what the work is for, which features belong, and how ambitious it is.
- **Cite only a changed choice.** When a principle changed a choice, write a line of its own in the PR body: `factory-principle: <name>: <the choice it changed, and the option it rejected>`. Cite `downstream-from-intent` only when no narrower principle changed the choice. Write no `factory-principle:` line for a principle that changed no choice. A PR with no citation is correct when no principle changed a choice.
- **Escalate with them.** An escalation's `factory-considered:` line names each principle skill that you considered, and says why none of them settles the question. A considered principle changed nothing, so it gets no `factory-principle:` line.

## An issue with no lock

An issue labelled `factory:no-lock` changes only prose, such as a skill's text. Its criteria are lazy readings and human checks, and it has no locked tests. A lazy reading names a case: a state, and what a reader that keeps only to the letter of the changed text does in that state. A human check says what the owner does and what they must see. The verifier lists it for the owner.

1. **Write the cases first.** Write each case that the issue's criteria name, before you change any prose. A case is a file `<EVALS_DIR>/<skill>/<case>.md`, with a `## State` section that sets up the criterion's state and a `## Criterion` section that says what the reader does in it. Take both from the criterion. `EVALS_DIR` is a setting in `.factory/config`, `evals` by default. Commit them.
2. **Change the prose.** Make no lock: don't run `lock-tests.sh`, and write nothing in `ACCEPTANCE_DIR`. The PR may change only Markdown files and files in `EVALS_DIR`, and the gate refuses any other file. If the work needs one, the issue needs locked tests: escalate (step 7).

Then go on from step 5, which audits the changed text with the cases. The verifier judges each case against its criterion, and its verdict names the lock `none`. A wrong case isn't locked: fix it in place, and the verifier judges it again.

## Skill text

A skill's text follows the standards for editing skills in `${CLAUDE_SKILL_DIR}/../audit/standards.md`. In step 5, before you open the PR, audit the branch's changes to skill text as `${CLAUDE_SKILL_DIR}/../audit/SKILL.md` says, with its `tools/audit.sh`. Then:

1. For each finding that you judge false, change no text for it. Quote it in the PR body with the reason why the quoted words don't break the standard that it names. The verifier judges each quoted finding, and the PR can't pass with one: the owner judges it too.
2. Fix the text for each other finding, then run each audit again on the changed text.
3. The PR body lists each `audit:` line of each run, with and without a case.

When `audit.sh` exits 2, escalate (step 7), and open no PR.

## Wrong tests

A test is wrong when it doesn't do what its criterion says: it doesn't build, leaks, is flaky, has broken setup, or misreads the criterion. A test that fails against code you believe is right is not wrong. Fix it without asking:

1. `bash ${CLAUDE_SKILL_DIR}/tools/lock-tests.sh --amend "<what's wrong>"` unlocks the tests.
2. Fix them, keeping everything the criterion requires, then run `lock-tests.sh` again to relock. The verifier checks every amendment against the criteria.
3. Ask whether a check could have caught the mistake before locking, such as a compiler setting, an analyzer rule or a step in `.factory/check.sh`. If one could, file it as a queue issue (see [Problems you notice](#problems-you-notice)).

After two amendments, `lock-tests.sh` refuses a third. Go to step 7, because repeated fixes to tests are a warning sign.

## Requests during the work

An issue is atomic: its criteria don't change once work starts. When the owner asks for something mid-way:

- **It fits the criteria:** do it. Don't ask permission for the task you were given.
- **It changes what the criteria say:** don't change the tests, and don't ask. Finish the issue as specified, and file the request as a queue issue (see [Problems you notice](#problems-you-notice)). `/shape` turns it into a new issue.
- **The criteria themselves are wrong or contradict each other:** escalate (step 7). That's a question about what the owner wants, not a request for permission.

## Problems you notice

File a problem you notice outside the issue's criteria as a queue issue, without asking the owner. The queue is the open issues labelled `factory:needs-refinement`, which `/shape` designs from. Give it the source `run`:

```bash
bash ${CLAUDE_SKILL_DIR}/../shape/tools/queue.sh new --source run "<the problem>" <<'EOF'
<what you saw, and where>
EOF
```

Don't fix it in this issue, and don't add it to the PR body.

## Commits

Each commit should build. Use the message style already in the repo's history.
