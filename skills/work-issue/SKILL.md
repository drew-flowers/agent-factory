---
name: work-issue
description: Build one shaped GitHub issue through to a verified pull request, writing and locking acceptance tests before any implementation, or, for an issue that changes only prose, writing its lazy-reading cases before the prose changes. Use when the owner asks to work on, pick up or build an issue or the next item in the backlog, or when run-milestone hands over an issue.
argument-hint: "[issue-number]"
---

# Work issue

Take one issue to a PR that has to prove itself. Issue: $ARGUMENTS. If that's empty, take the oldest open `factory:ready` issue whose dependencies are closed. If there isn't one, say so and stop.

Stay inside the issue. Anything else you notice goes in a queue issue, not the diff (see [Problems you notice](#problems-you-notice)).

## Workflow

1. **Start.** Read the issue, `CLAUDE.md`, and the specs and ADRs that the issue's `## Docs` section names. If it has no `## Docs` section, read the docs index, and each doc whose entry in the index names a thing that the issue changes, such as a script, a skill, a label or a setting. Read the project's `REVIEW.md` too, if it has one: the verifier judges the PR by it. The base branch is `milestone-<M>` if the issue belongs to milestone M (`gh api "repos/{owner}/{repo}/issues/<N>" --jq .milestone.number`), otherwise the trunk, which `bash ${CLAUDE_SKILL_DIR}/tools/trunk.sh` prints. If your brief holds an escalation and the owner's decision on it, the decision answers the escalation: do what it says, within the issue, as `clarifications-keep-their-scope` says. If an `issue-<N>-...` branch already exists on origin, an earlier run started this issue: check it out and carry on from the first step whose result isn't on the branch, the issue or its PR, such as the lock tag or the PR. Otherwise:

   ```bash
   git fetch origin
   git switch -c issue-<N>-<short-slug> origin/<base>
   gh api "repos/{owner}/{repo}/issues/<N>/labels" -f 'labels[]=factory:in-progress'
   gh api -X DELETE "repos/{owner}/{repo}/issues/<N>/labels/factory:ready"
   ```

   An issue labelled `factory:no-lock` changes only prose, and has no locked tests: steps 2 to 4 don't apply. Follow [An issue with no lock](#an-issue-with-no-lock) instead.
2. **Write the acceptance tests** in `ACCEPTANCE_DIR` (see `.factory/config`), at least one per criterion, working only from the issue. Test what the criterion says, as the `test-behavior-not-implementation` skill says. When a criterion names a class of input, such as "non-numeric", "invalid" or "missing", list the hostile members of that class and cover each one. Find them in the criterion, the docs that the issue names, and the rules in the project's `REVIEW.md`. Cover each hostile input that those rules list. Then add the members that follow from the language and from the source of the value. Text from a command line has edges that a value from a parser doesn't, and the reverse. Text that your code reads as raw bytes from a command line, a file, the environment or a network can hold bytes that aren't valid UTF-8, control characters such as NUL, newline, tab and escape, and a value that is empty or very long: cover these, in any language. A value that a parser has already decoded reaches the code as a typed object, such as a number, a string or a list, so those byte-level cases can't reach it. For such a value, cover the edges of the types the parser can return instead, and add no byte-level case: not even a string with a NUL or a newline, because the project's own rules for that value decide which strings matter. A case that can't reach the code proves nothing, and it hides the cases that can. The verifier finds the edges in the same way, and each one it finds costs a round.

   - **A property criterion** ("for every <input> in <class>, <rule> holds") needs a test that generates inputs from the class, and checks the rule on each one. Seed the generator with the criterion's fixed seed. If the criterion names no seed, write a number in the test. Never seed from the time or the process. Then each run checks the same inputs, and a failure repeats. Also give each edge that the criterion names a case of its own.
   - **A budget criterion** ("<measure> on <fixture> is at most <number>") needs its fixture, its measurement and each helper that they use in `ACCEPTANCE_DIR`, where the lock holds them with the test. A file in `ACCEPTANCE_DIR` that `ACCEPTANCE_TESTS` in `.factory/config` matches is a test, and needs a passing result. So make the fixture in the test itself, or in a file in `ACCEPTANCE_DIR` that `ACCEPTANCE_TESTS` doesn't match.

   Run `.factory/check.sh .`. Fix each failure that it reports, other than an assertion of a new test, before you lock the tests: after the lock, a fix to a test costs an amendment of the lock, as [Wrong tests](#wrong-tests) says. A test that already passes proves nothing.

   Then check each new test against the project's rules for tests: the rules in its `REVIEW.md` that ban a kind of test, such as a probe or a duplicate of another test. For a rule against a duplicate, also search the locked tests in `ACCEPTANCE_DIR` for a test that checks what the new test checks. Before you lock the tests, change each new test that breaks a rule so that it keeps to the rule. For a duplicate, remove from the new test each check that another test already makes, and remove the new test when no check is left in it. The verifier judges each new test by the same rules.

   For a `type:bug` issue, the tests must reproduce the reported symptom, using only what already exists on the base branch: no new functions, types or files the fix will add. The verifier runs them against the base branch, and a test that passes there, or doesn't build there, hasn't reproduced the bug.
3. **Lock them:** `bash ${CLAUDE_SKILL_DIR}/tools/lock-tests.sh`. It locks the tests with the lock tag `acceptance/<N>`, which the factory-lock workflow creates. When the script refuses, it prints the refusal and exits 1. When the refusal names a fix and says to run `lock-tests.sh` again, make that fix and run it again. Each other refusal stops the work: go to step 7. If it warns that no tag came in time, run it again. If that run warns too, go to step 7. From here the issue's criteria can't change, so a locked test changes only by an amendment that item 1 of step 7 allows. When the code and a locked test disagree, and the test does what its criterion says, change the code.
4. **Implement** what the criteria require, with the design that you would want to maintain. Follow the principle skill `from-first-principles`. When the issue names a class, or its criteria give examples of one, build the class. Write one rule that covers each member, used in each place that takes a member of the class, such as each command that takes the value, and no branch for each example. The locked tests check the examples, but the user asked for the class. A later change also extends one rule more easily than a list of cases. The class is part of the issue. Build nothing that the issue and its class don't need. Outside `ACCEPTANCE_DIR`, add a lower-level test for each member of the class that the locked tests don't check. Commit as you go.
5. **Run `.factory/check.sh .`** until it passes. If `git diff --name-only origin/<base>...HEAD -- 'skills/*.md'` prints a file, audit the changed text as [Skill text](#skill-text) says. Then rebase on `origin/<base>` so the branch is current.
6. **Open and verify.** Push, then open the PR:

   ```bash
   gh api "repos/{owner}/{repo}/pulls" -f base=<base> -f head=issue-<N>-<short-slug> -f title="<title>" -f body="Closes #<N>" --jq .number
   gh api "repos/{owner}/{repo}/issues/<N>/labels" -f 'labels[]=factory:review'
   gh api -X DELETE "repos/{owner}/{repo}/issues/<N>/labels/factory:in-progress"
   ```

   Keep the body to that line plus any notes for the owner, the `factory-principle:` lines from [Principles](#principles), the `factory-choice:` lines from step 7, the `factory-criterion-narrowed:` lines from [Narrowing a criterion](#narrowing-a-criterion-to-the-owners-decision), the audit's lines and answers from [Skill text](#skill-text), and the old faults that the principle skill `findings-are-about-the-diff` lists there. Write no plan and no account of how you built it, so the verifier judges the result alone.

   Then wait for CI: `bash ${CLAUDE_SKILL_DIR}/tools/ci-wait.sh <PR>`.
   - **Exit 0:** CI passed, or there is none. Go on.
   - **Exit 1:** a run failed. When the failure names something that only the owner can change, as item 1 of step 7 says, go to step 7. Otherwise fix the CI failure and push, then wait again, before you ask for a verdict. A verdict on a head that CI failed wastes a round.
   - **A run that GitHub cancelled before it started,** such as for lack of a runner, isn't a failure of the work. Re-run it once with `gh api -X POST "repos/{owner}/{repo}/actions/runs/<run id>/rerun-failed-jobs"` and wait again. The run id is the number after `/actions/runs/` in the run's `details_url`. If it's cancelled again, go to step 7.
   - **Exit 2:** CI is still running after `FACTORY_CI_WAIT` seconds. Run `ci-wait.sh` again.

   If `run-milestone` asked you only to build, stop here and report the PR number and its branch to `run-milestone`. Otherwise invoke the `verify-pr` skill with the PR number.

   A `human` verdict goes to the gate, as a pass does: the gate sends the PR to the owner, or flags it in a milestone.

   **On a pass or a `human` verdict**, run `bash ${CLAUDE_SKILL_DIR}/tools/land.sh <PR>` straight away, and report its last line. Its last line says what to do next:
   - `LAND: MERGED`: report the merge.
   - `LAND: CI STILL RUNNING`: run `land.sh` again.
   - `LAND: CI FAILED`: act on the run as the CI list above says, then run `land.sh` again. After a push, verify again.
   - `LAND: BEHIND`: run `git fetch origin`, rebase the branch on `origin/<base>` and push it with `git push --force-with-lease`, then run `land.sh` again. If the rebase conflicts, abort it and go to step 7.
   - `LAND: NEEDS VERDICT`: the PR has no verdict that counts, such as after a push. Invoke the `verify-pr` skill with the PR number, then run `land.sh` again.
   - `LAND: NEEDS OWNER`: report the gate's reasons. The owner decides.
   - `LAND: REFUSED`: read the reasons above it. Fix each reason that a change within the issue fixes. For each other reason, go to step 7.

   Between a verdict and `land.sh`, push only where an item of the list above says to: a new commit changes the verified patch, and the verdict no longer counts. Sort each non-blocking finding as `findings-are-about-the-diff` says. Put each of the PR's non-blocking findings in the PR body as a note, and file each one that asks for a change as a queue issue (see [Problems you notice](#problems-you-notice)).

   **On a fail**, sort each finding as `findings-are-about-the-diff` says. For each of the PR's findings that came in an earlier round too, or that your fix for it didn't resolve, first invoke the `attack-the-premise` skill, and do what it says, before you change anything for that finding or go to step 7 for it. Then fix each of the PR's findings. For a finding with the cause `criterion` that says a criterion of this issue is false in some states because of the owner's `factory-decision:`, [Narrowing a criterion](#narrowing-a-criterion-to-the-owners-decision) says whether the fix is a narrowing of the criterion. Push, wait for CI as above, and verify again. Repeat this until the verdict is a pass or `human`, or until a condition below sends you to step 7. Go to step 7 when:
   - a finding comes back after you attacked its premise,
   - the fix needs a behaviour that a criterion's words don't give, as step 7 says, or
   - four rounds have failed, whatever the reason.

7. **Decide.** Each step of this skill that stops the work sends you here. A fix comes here too when it needs a behaviour that a criterion's words don't give, such as a case that the criterion doesn't address.

   1. List each option that is in your power and that the gate could accept. You change no locked test yourself, except by an amendment of this issue's own lock: the fix of a wrong test that [Wrong tests](#wrong-tests) allows, or the amendment for a choice that item 3 allows. A way round a failing check or a step of this skill is never an option, such as a change that stops a check or a CI job from running, or a PR with no audit. Each of these hides a failure. An error or a failure that names something that only the owner can change, such as a program that isn't installed, a secret that isn't set in the repo's settings or a missing CI runner, doesn't clear with a run or a change to the branch: only the owner can act. When a tool's error names neither such a thing nor a fault in the work, such as an answer that the tool couldn't read, running the tool again is the option that is best on all three tests.
   2. Judge each option by three tests:
      1. It best serves the issue's Goal.
      2. It is the easiest to maintain.
      3. It is the most consistent with the existing patterns, with no special case.
   3. Take an option without the owner when all of these hold:
      - It is the best on all three tests, and the options don't differ in intent.
      - It contradicts no line of the specs and the ADRs.
      - It contradicts no criterion of another open issue of the milestone. It also changes nothing that such a criterion names, such as a line prefix, a label, a command or a file.
      - It needs no new behaviour in another issue, and no change to a locked assertion of another issue, open or closed.

      For the second and the third, read each line of the specs, the ADRs and the bodies of the milestone's other open issues that names a thing that the option changes, such as a script, a value, a label or a line prefix. For the fourth, search the tests as **Needs** below says. `gh api --paginate "repos/{owner}/{repo}/issues?milestone=<M>&state=open"` lists the milestone's open issues.

      When the option gives the issue's own criterion a behaviour that the criterion's words don't give, amend the lock for that case with items 1 and 2 of [Wrong tests](#wrong-tests), with the choice as the reason: add assertions for the case, and remove or weaken none. For an issue with no lock, add the case to its case files, and remove nothing from them.

      For each option that you take, write a line in the PR body: `factory-choice: <what stopped the work>: <the option taken>: <why it is the best on the three tests>`. The line also names the other options. The verifier judges the line against each condition above, and fails the PR when the choice breaks one. Then carry on from the step that sent you here.
   4. Escalate in each other case:
      - The options differ in intent.
      - No option is the best on all three tests.
      - An option contradicts a line of a spec or an ADR. The escalation lists that option with each line that it contradicts.
      - An option contradicts or changes what a criterion of another open issue of the milestone names. The escalation lists that option with that criterion.
      - An option needs a new behaviour in another issue or a change to a locked assertion of another issue, or a locked test of this issue's own criterion checks a state in which that criterion is false under the option. The escalation writes **Needs** under that option, as this step says below.
      - Only the owner can act, as item 1 says. The escalation asks the owner to do that work.
      - Item 1 leaves no option.

      An option that goes to the owner gets no `factory-choice:` line.

   To escalate, post a comment on the issue that starts with `factory-escalation:`, add `factory:needs-human`, and stop. The rest of the comment's first line states the question that the owner decides. Below that line, the comment says what happened and lists the options, each with the criteria of the issue that it makes false, as the next paragraph says. It has a `factory-considered:` line, as [Principles](#principles) says. Invoke the `ste` skill on the comment first, because the owner decides from it with no session to ask. The owner answers with a later comment that starts with `factory-decision:`, and `run-milestone` then gives the escalation and the decision to a fresh builder.

   A criterion of the issue is false under an option when, in a state that the criterion covers, the option's rule gives a result other than the criterion's result. Before an option goes to the owner, find each such criterion: run the probes "Conflicting criteria" and "Criteria against specs" of the `check-criteria` skill on the issue's own criteria, with the option's rule as one more line of the specs that the issue names. Under each option in the escalation, write the list of the criteria of the issue that are false under the option. For each listed criterion, read each of its locked tests, and give the criterion one of these:

   - When a locked test of the criterion checks a state in which the criterion is false under the option: no narrowed words. The paragraph on **Needs** below says where that locked test goes.
   - When no locked test of the criterion checks a state in which the criterion is false under the option: the criterion's narrowed words. The narrowed words state the option's rule as their limit, still cover each state that the criterion's locked tests check, and give no other result for those states. The issue keeps its words until the owner chooses the option, and that choice approves the narrowed words.

   An empty list is the line "No criterion of this issue is false under this option." The list goes with each other line that item 4 gives the option, such as each line of a spec or an ADR that the option contradicts. For an issue with no lock, the cases in its case files take the place of the locked tests.

   **Needs**, which item 4 writes under an option, names each new behaviour in another issue that the option needs, each locked assertion of another issue that pins a value that the option changes, and each locked test of this issue's own criterion that checks a state in which that criterion is false under the option, by its path and its line. To find the locked assertions of another issue, search the tests in `ACCEPTANCE_DIR` for each value that the option changes, as the tests pin it now, such as with `grep -rn '<value>' <ACCEPTANCE_DIR>`, and read each line that the search prints. When the owner chooses an option with **Needs**, `run-milestone` prepares that work for the owner's approval, before a builder gets the decision.

## A decision outside the issue

The owner can also decide in a conversation with you, or by a PR that the owner merges to unblock the work. Such a decision isn't on the issue yet. Record it on the issue before you act on it, so that each decision of the owner is on an issue:

1. Post an escalation in each of these cases:
   - The issue has no comment that starts with `factory-escalation:`.
   - A comment that starts with `factory-decision:` comes after the issue's newest escalation.
   - The issue's newest escalation doesn't state the question that the owner's decision answers.

   The escalation is a comment that starts with `factory-escalation:`, with the parts that step 7 of the [Workflow](#workflow) gives it. Leave the issue's labels as they are, because the owner has decided. When the issue's newest escalation states that question and has no decision after it, post no escalation. Item 2 then answers that escalation.
2. Post a comment that starts with `factory-decision:` and quotes the owner's words. When the owner decided by a PR that the owner merged, the comment links that PR.

Then act on the decision as **Start**, step 1 of the [Workflow](#workflow), says for the owner's decision on an escalation.

## Principles

A principle skill is a skill whose description starts with `Principle:`: one of the plugin's, or one in the project's `.claude/skills/`. It settles a decision that the criteria and the docs leave open, and it triggers in the situation that its description names.

- **Precedence.** First the criteria, the locked tests and the rules that the check runs. Then the owner's `factory-decision:` on the issue. Then the specs and the ADRs, then the steps of this skill and `REVIEW.md`. Then the principle skills, and last your own taste. A principle never changes what a criterion means. Step 7 says when its three tests settle a behaviour that a criterion's words don't give.
- **Decide by them.** When a step sends you to step 7, step 7 decides, and the principles help you judge the options by its three tests. When a principle skill settles a choice that the criteria and the docs leave open, and no case of item 4 of step 7 holds for it, make that choice, and don't ask the owner. Ask the owner only in the cases that step 7 escalates.
- **Cite only a changed choice.** When a principle changed a choice, write a line of its own in the PR body: `factory-principle: <name>: <the choice it changed, and the option it rejected>`. When more than one principle changed the same choice, cite only the narrowest of them. Write no `factory-principle:` line for a principle that changed no choice.
- **Escalate with them.** An escalation has a line `factory-considered: <names>: <why none of them settles the question>`. `<names>` is the name of each principle skill that you considered, with a comma between two names. It names at least one. `<why none of them settles the question>` says why item 4 of step 7 sends the question to the owner. It says each of these that holds:
  - When no option is the best on all three tests, it says which test no option wins.
  - When the options differ in intent, it says how they differ.
  - When another case of item 4 holds, it names that case.

## An issue with no lock

An issue labelled `factory:no-lock` changes only prose, such as a skill's text. Its criteria are lazy readings and human checks, or, for an issue that also has the label `factory:light`, criteria that each name a file and the change in it. It has no locked tests. A lazy reading names a case: a state, and what a reader that keeps only to the letter of the changed text does in that state. A human check says what the owner does and what they must see. The verifier lists it for the owner.

1. **Write the cases first.** For an issue that also has the label `factory:light`, write no case, and go to step 2. For each other issue, write each case that the issue's criteria name, before you change any prose. A case is a file `<EVALS_DIR>/<skill>/<case>.md`, with a `## State` section that sets up the criterion's state and a `## Criterion` section that says what the reader does in it. Take both from the criterion. `EVALS_DIR` is a setting in `.factory/config`, `evals` by default. Commit them.
2. **Change the prose.** Rewrite in place each step and each line whose behaviour the criteria change, so that it states what the criteria say, as the principle skill `from-first-principles` says. Make no lock: don't run `lock-tests.sh`, and write nothing in `ACCEPTANCE_DIR`. Change only Markdown files and files in `EVALS_DIR`. If a criterion needs a change to any other file, the issue needs locked tests: go to step 7.

Then go on from step 5, which audits the changed text as the audit skill's "When to run it" says. The verifier judges each case against its criterion, and its verdict names the lock `none`. A case is wrong when it doesn't say what its criterion says. A case isn't locked: fix a wrong case in place, and the verifier judges it again.

## Skill text

A skill's text follows the standards for editing skills in `${CLAUDE_SKILL_DIR}/../audit/standards.md`. In step 5, before you open the PR, audit the branch's changes to skill text as `${CLAUDE_SKILL_DIR}/../audit/SKILL.md` says, with its `tools/audit.sh` and `--base origin/<base>`. Sort each finding as `findings-are-about-the-diff` says. Then, for the PR's findings:

1. A finding is false only when the standard that it names shows that its quoted words don't break that standard. Quote each false finding in the PR body with that reason, and change no text for it. The verifier judges each quoted finding, and the PR can't pass with one: the owner judges it too.
2. Fix the text for each other finding, then run each audit again on the changed text.
3. The PR body lists each `audit:` line of each run that the audit skill's "When to run it" gives.

When `audit.sh` exits 2, go to step 7: its item 1 says when to run `audit.sh` again. Open no PR until each audit exits 0 or 1, and each of the PR's findings is fixed or quoted as item 1 says.

## Wrong tests

A test is wrong when it doesn't do what its criterion says: it doesn't build, leaks, is flaky, has broken setup, or misreads the criterion. A test that does what its criterion says isn't wrong, when the code fails it, and when its criterion contradicts another criterion: that contradiction goes to step 7. Fix a wrong test without asking:

1. `bash ${CLAUDE_SKILL_DIR}/tools/lock-tests.sh --amend "<what's wrong>"` unlocks the tests.
2. Fix the fault that makes the test wrong, and change no other assertion. Then run `lock-tests.sh` again to relock. The verifier checks every amendment against the criteria.
3. File a queue issue (see [Problems you notice](#problems-you-notice)) that names the mistake, and asks for a check that catches such a mistake before the lock, such as a compiler setting, an analyzer rule or a step in `.factory/check.sh`.

When `lock-tests.sh --amend` refuses, go to step 7, because repeated fixes to tests are a warning sign.

## Narrowing a criterion to the owner's decision

The owner's `factory-decision:` on this issue can make a criterion of this issue false in some states. This is the one change to the issue's criteria after its tests are locked that needs no amendment by the owner (ADR 0061). Narrow the criterion yourself, and don't escalate, when all of these hold:

- The issue has a comment that starts with `factory-decision:`, and the criterion is false in some states because of that decision's rule. A request of the owner during the work is no decision (see [Requests during the work](#requests-during-the-work)).
- No locked test of the criterion checks a state in which the criterion is false under the decision's rule. For an issue with no lock, no case file of the criterion checks such a state.

Write the narrowed words so that they state the decision's rule as their limit, cover each state that the criterion's locked tests check, and give no other result for those states. Then write a line of its own in the PR body: `factory-criterion-narrowed: <old words> -> <new words>: <the decision>`. The old words are the criterion's words, the new words are the narrowed words, and the last part quotes or links the decision. Change no locked test, and make the code meet the new words. The verifier judges the line, and the milestone PR lists it for the owner.

When a locked test of the criterion checks a state in which the criterion is false under the decision's rule, write no such line, and go to step 7. Never narrow without a decision, and never widen a criterion: each stays the owner's.

## Requests during the work

An issue is atomic: its criteria don't change once work starts, except as [Narrowing a criterion](#narrowing-a-criterion-to-the-owners-decision) says. When the owner asks for something mid-way:

- **It fits the criteria:** do it. Don't ask permission for the task you were given.
- **It changes what the criteria say:** don't change the tests, write no `factory-criterion-narrowed:` line, and don't ask. Finish the issue as specified, and file the request as a queue issue (see [Problems you notice](#problems-you-notice)). `/shape` turns it into a new issue.
- **The criteria themselves are wrong or contradict each other:** go to step 7.

## Problems you notice

File a problem you notice outside the issue's criteria as a queue issue, without asking the owner. The queue is the open issues labelled `factory:needs-refinement`, which `/shape` designs from. Give it the source `run`:

```bash
bash ${CLAUDE_SKILL_DIR}/../shape/tools/queue.sh new --source run "<the problem>" <<'EOF'
<what you saw, and where>
EOF
```

Don't fix it in this issue. Don't add it to the PR body, except for an old fault that `findings-are-about-the-diff` lists there.

## Commits

Each commit builds. Use the message style already in the repo's history. A commit message says what the commit changes and why, and names each fault that the commit fixes.
