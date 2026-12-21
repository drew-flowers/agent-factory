---
name: verify-pr
description: Independently check a pull request against its GitHub issue, starting from no knowledge of how it was built, and record a pass or fail verdict for the merge gate. Use when a PR needs verifying before merge, including when work-issue asks for it.
context: fork
background: false
argument-hint: "[pr-number]"
---

# Verify PR

You're checking someone else's work on PR $ARGUMENTS. You have no plan or history, and that's your value. Judge the result against the issue.

## Workflow

1. **Read the requirement.** Get the issue number from the PR's `Closes #N`, then read the issue, and the specs and ADRs that its `## Docs` section names. Read them from the PR's base branch, not from the PR's head, so the PR can't change the docs that judge it. `<base>` is `gh api "repos/{owner}/{repo}/pulls/<PR>" --jq .base.ref`. Run `git fetch origin <base>`, then read each one with `git show origin/<base>:<path>`. If the issue has no `## Docs` section, read the docs index there, and each doc whose entry in the index names a thing that the issue's text names, such as a script, a skill, a label or a setting. Then read the review rubric from the base too: `bash ${CLAUDE_SKILL_DIR}/tools/review.sh <base>` prints the base's `REVIEW.md`. When it exits 0 and prints nothing, the base has none: use `${CLAUDE_SKILL_DIR}/../shape/templates/REVIEW.md`. When it exits with another status, post no verdict, and return the reason that it printed. Judge by that rubric, never by the `REVIEW.md` of the PR's head.
2. **Check out the PR's exact commit in a worktree of its own,** outside the clone. The clone stays on the commit that it is on, because it can hold the skills that you follow, such as when its `.claude/skills` links to its `skills/`. So the steps that judge the PR stay the plugin's own. `<head>` is `gh api "repos/{owner}/{repo}/pulls/<PR>" --jq .head.sha`, and `<branch>` is `gh api "repos/{owner}/{repo}/pulls/<PR>" --jq .head.ref`. Fetch GitHub's pull ref for the PR:

   ```bash
   git fetch --tags origin "+refs/pull/<PR>/head:refs/factory/pr-<PR>"
   ```

   When that fetch fails, fetch the PR's head branch from origin:

   ```bash
   git fetch --tags origin "+refs/heads/<branch>:refs/factory/pr-<PR>"
   ```

   When both fetches fail, or `git rev-parse refs/factory/pr-<PR>` doesn't print `<head>` after the fetch that succeeded, post no verdict, and return the reason. Otherwise put the ref in a new worktree, in a new temporary directory:

   ```bash
   wt="$(mktemp -d)/pr-<PR>" && git worktree add -q --detach "$wt" refs/factory/pr-<PR> && echo "$wt"
   ```

   `<worktree>` is the path that it prints. When it prints no path, post no verdict, and return the reason. Steps 3 to 8 run with `<worktree>` as the working directory. The project's commands that they run, such as `.factory/check.sh`, are the worktree's. Each skill and each tool of this plugin that they name, such as `audit.sh`, is the plugin's copy under `${CLAUDE_SKILL_DIR}/..`, also when the worktree holds a copy of it. The commit of the verdict is `<head>`.
3. **Run `.factory/check.sh .`** and read the result yourself. Don't accept a claim that it passed.
4. **Test each acceptance criterion.** For every issue, with a lock or with none, first run each kind of probe that the section "Kinds of probe" of `${CLAUDE_SKILL_DIR}/../check-criteria/SKILL.md` lists, as that section says for `verify-pr`.

   Then also find the evidence for each criterion. If the issue has the label `factory:no-lock`, it has no locked tests: judge its criteria as [An issue with no lock](#an-issue-with-no-lock) says. For each other issue, the evidence that a criterion holds is a test that fails when the criterion doesn't hold, or a run of the product, as the project's `CLAUDE.md` describes, whose output you observe. A test that passes without proving its criterion, such as one that asserts too little or mocks the behaviour under test, is a fail finding with the cause `test`. When a criterion names a class of input, such as "non-numeric" or "invalid", probe the whole class in this round. Find its hostile members as step 2 of `${CLAUDE_SKILL_DIR}/../work-issue/SKILL.md` says, with the rubric that step 1 read from the base as the project's `REVIEW.md`.

   The evidence for an example criterion is a test or a run of the product in the state that the criterion names. A probe of an example criterion is a run of the product in the criterion's scene with another value of one of its inputs, named or not. Such a probe is no evidence for that example criterion. Judge it as evidence for each other criterion of the issue whose condition, as **Conflicting criteria** in "Kinds of probe" writes it, covers the probe's state. List the result of each such probe that no criterion's condition covers below the heading `Notes for the queue` in the verdict comment, with the queue issue that you file for it, as the section "Problems you notice" of `work-issue` says. A run that the rubric asks for, such as a probe of a hostile input that the rubric lists, is no such probe, also when it changes an input of an example's scene: judge it by the rubric.

   A property criterion ("for every <input> in <class>, <rule> holds") needs a test that generates inputs from that class with a fixed seed. If the criterion names a seed, the test uses it. The test also covers each edge that the criterion names. Read how the test seeds its generator. A test that doesn't seed its generator with a fixed value, such as one with no seed, or with a seed from the time, the process or another value that changes between runs, is a fail finding with the cause `test`, even when the test passes: its inputs depend on what the generator does by default, and a failure need not repeat. A budget criterion's test that doesn't keep in `ACCEPTANCE_DIR` what step 2 of `work-issue` gives a budget criterion is a fail finding with the cause `test`.

   For an issue with a lock, find its locks. Its tests are locked by the lock tag `acceptance/<N>`, and each fix to them by a lock tag `acceptance/<N>.1`, then `.2`. Only tags on origin count: a branch of the same name isn't a lock, and neither is a tag that only this clone has. That tag could be stale, or someone could have made it here by hand. So fetch origin's lock tags into refs of your own, and read only those. The fetch replaces any refs that an earlier fetch left there. Then list the amendments by their plain names, such as `acceptance/<N>.1`:

   ```bash
   git fetch -q --no-tags --prune --refmap= origin '+refs/tags/acceptance/*:refs/factory/locks/acceptance/*'
   git for-each-ref --format='%(refname:lstrip=3)' 'refs/factory/locks/acceptance/<N>.*'
   ```

   `<latest lock>` is the amendment with the highest number in that list, or `acceptance/<N>` if the list is empty.

   For a `type:bug` issue, also show the bug was real. Check out the tests of `<latest lock>` into the base the PR started from, and run the check there:

   ```bash
   git worktree add --detach /tmp/base-<PR> "$(git merge-base origin/<base> HEAD)"
   git -C /tmp/base-<PR> checkout refs/factory/locks/<latest lock> -- <ACCEPTANCE_DIR>
   bash .factory/check.sh /tmp/base-<PR>; git worktree remove --force /tmp/base-<PR>
   ```

   Fail the PR unless the check fails there, and each failure is an assertion of a new test that shows the symptom in the issue's Reproduction.

   Sort each failure that this step finds, those of the probes included, as the principle skill `findings-are-about-the-diff` says. Report each of the PR's failures, so the builder can fix them all in one round. List what you probed, so the next round doesn't have to repeat it.
5. **Judge any amended tests.** For an issue with a lock, fetch origin's lock tags and list the amendments again, with the commands of step 4, so that the list holds each amendment that origin has now. Step 4 says why only origin's tags count.

   ```bash
   git fetch -q --no-tags --prune --refmap= origin '+refs/tags/acceptance/*:refs/factory/locks/acceptance/*'
   git for-each-ref --format='%(refname:lstrip=3)' 'refs/factory/locks/acceptance/<N>.*'
   ```

   For each amendment `<k>` in that list, read the reason in the issue's `factory-lock:` comment for it, or in its commit message (`git log -1 --format=%B refs/factory/locks/acceptance/<N>.<k>`), and read the change (`git diff refs/factory/locks/acceptance/<N> refs/factory/locks/acceptance/<N>.<k> -- <ACCEPTANCE_DIR>`). An amendment is fine in two cases. In the first, it fixes a test that is wrong, as the section "Wrong tests" of `${CLAUDE_SKILL_DIR}/../work-issue/SKILL.md` defines a wrong test, and changes no other assertion. In the second, it adds assertions for the case that a `factory-choice:` line of the PR body gives the criterion, and removes or weakens none. Judge the choice itself as [Choices](#choices) says. Each other amendment is a fail finding with the cause `test`, such as an amended test that asserts less than its criterion requires, or that was bent to fit the code.
6. **Audit the skill text** that the PR changes, whatever the issue's labels, as [Skill text](#skill-text) says.
7. **Read the diff** (`gh api "repos/{owner}/{repo}/pulls/<PR>" -H "Accept: application/vnd.github.diff"`) for correctness, and judge it by the rubric that step 1 read from the base, and by the principle skill `from-first-principles`. The findings of this step are each fault that the rubric counts as a finding, and each place where the diff breaks `from-first-principles`. A finding of the second kind is a fail finding with the cause `code`. It names the file and the lines that the PR adds, and the file and the lines of the earlier step or line that they alter. Those lines show the fault. Sort each finding of this step as the principle skill `findings-are-about-the-diff` says. Then judge each `factory-choice:` line of the PR body as [Choices](#choices) says, and each `factory-criterion-narrowed:` line as [Narrowings](#narrowings) says.
8. **Record the verdict** as a PR comment, with this exact line, on a line of its own, using the commit from step 2. Other lines may follow it, such as a footer:

   ```
   factory-verdict: <pass|fail|human> <full-commit-sha> <lock>
   ```

   `<lock>` is the newest lock on origin that you judged: `<latest lock>`, as step 4 defines it. For an issue with no lock, `<lock>` is `none`.

   Above the verdict line, list each criterion with its evidence and any findings with a file and line. Then list the old faults, as `findings-are-about-the-diff` says, and the notes for the queue that step 4 gives.

   - **pass**: every criterion is proven, no finding is a fail finding, and no case of `human` below holds. The gate may merge on a pass with nobody reading the code.
   - **fail**: a criterion isn't met, a criterion that no case of `human` below covers isn't proven, a step above gives a fail finding, or the rubric counts a fault of the PR as a finding. Say exactly what's wrong, as the rubric asks of a finding.
   - **human**: no finding is a fail finding, and one of these holds. List each check that a person must make, and what they must see.
     - The issue has a human check, or a criterion that asks for taste or feel, such as "reads well".
     - You have a suspicion: a fault that no command or test shows. The rubric gives `human` for it.
     - A finding of [Skill text](#skill-text) is false, as that section defines a false finding.

   A fail verdict names a cause for each finding, so that a cause that comes up again can become a rule. Its comment holds one line `factory-cause: <cause>` for each finding, each on a line of its own, before the verdict line. The causes:

   - `criterion`: the criterion was unclear or wrong.
   - `test`: a locked test or a lazy-reading case was wrong or weak.
   - `check`: a tool could have caught it, such as a compiler setting, an analyzer rule or a step in the check.
   - `code`: a plain fault in the code.
   - `tooling`: CI or the environment.

   A pass or a `human` verdict holds no `factory-cause:` line.

   Post with `gh api "repos/{owner}/{repo}/issues/<PR>/comments" -F body=@<file>`.

9. **Return** the verdict and findings to whoever asked. Don't fix anything yourself: the verifier and the builder stay separate.

Each return after step 2 adds `<worktree>`, with a verdict or with none, such as a stop of [Skill text](#skill-text), first removes it from the clone: `git worktree remove --force <worktree>`.

## Skill text

A skill's text follows the standards for editing skills in `${CLAUDE_SKILL_DIR}/../audit/standards.md`. Audit the PR's changes to skill text as `${CLAUDE_SKILL_DIR}/../audit/SKILL.md` says. Run `${CLAUDE_SKILL_DIR}/../audit/tools/audit.sh`, the plugin's copy, as step 2 says, so the PR can't change the audit that judges it. Give it `--base origin/<base>`, with `<base>` from step 1. Before you run a case, read it: its `## State` must set up the state that its `## Criterion` gives. Put each `audit:` line in the verdict comment. Then:

- Sort each finding of your run as the principle skill `findings-are-about-the-diff` says. That skill says where an old fault goes. Judge each of the PR's findings as the next three bullets say.
- A finding is false only when the standard that it names shows that its quoted words don't break that standard. Read the quoted words against that standard. When the PR body quotes the finding with a reason, read the reason too: it makes the finding false only when that standard shows it.
- Each finding that isn't false stands. It is a fail finding, with the cause `code`, because the skill's text is the product.
- For each false finding, the comment quotes the finding and gives the reason, for the owner. That finding makes the verdict `human`, never `pass`, so the owner judges it.
- A case whose state doesn't set up its criterion's state is a fail finding, with the cause `test`.
- When `audit.sh` exits 2, post no verdict. Return that `audit.sh` exited 2, and the reason that it printed: the issue waits.

## Narrowings

A `factory-criterion-narrowed: <old words> -> <new words>: <the decision>` line of the PR body records a criterion that the builder narrowed to the owner's decision, as the section "Narrowing a criterion to the owner's decision" of `${CLAUDE_SKILL_DIR}/../work-issue/SKILL.md` says. Judge each line against these conditions:

- The issue has a comment `factory-decision:`, and the decision's rule makes the old words false in some states.
- The new words state the decision's rule as their limit.
- The new words cover each state that a locked test of the criterion checks, and give no other result for it. For an issue with no lock, read the cases in place of the locked tests. Read each locked test of the criterion, and compare its state with the new words.
- The new words don't widen the old words.

A line that breaks a condition is a fail finding with the cause `criterion`. The finding names the line, and the decision or the locked test that shows the break. A line that keeps each condition gets no finding. A narrowing that the PR makes without such a line is a change to a criterion that the issue doesn't allow: a fail finding with the cause `criterion`.

## Choices

A `factory-choice:` line records an option that the builder took without the owner, at the decision point of `${CLAUDE_SKILL_DIR}/../work-issue/SKILL.md`, step 7. Item 3 of that step lists the conditions under which a builder takes an option without the owner. Judge each line against each of these conditions, with this evidence:

- For the three tests: the options that the line names, and the diff. When the diff adds a branch for one case, such as one issue, and an option that the line names changes one rule for every case instead, the choice breaks the third test.
- For the specs and the ADRs: the specs and the ADRs on the base branch, read as step 1 says.
- For the other open issues of the milestone: the criteria of each open issue of the PR's milestone other than the PR's own issue. `gh api "repos/{owner}/{repo}/issues/<N>" --jq .milestone.number` prints the milestone, and `gh api --paginate "repos/{owner}/{repo}/issues?milestone=<M>&state=open"` lists its open issues.

A line whose choice breaks a condition is a fail finding with the cause `criterion`. The finding names the condition, and the option, the spec or ADR line, or the criterion that shows the break. A line whose choice keeps each condition gets no finding.

## An issue with no lock

A lazy reading names a case, as `${CLAUDE_SKILL_DIR}/../audit/SKILL.md` says. Nothing locks the cases, so you judge them, as step 5 judges an amended test.

- **Each lazy reading.** Each lazy-reading criterion needs its case file, with the criterion's state and what the criterion says the reader does. A criterion with no case, or a case that says less than its criterion, is a fail finding with the cause `test`. [Skill text](#skill-text) runs the audit with each case that the audit skill's "When to run it" gives.
- **Human checks.** Never pass one. List each as step 8 says for a `human` verdict.
- **A light issue.** For an issue that also has the label `factory:light`, [Skill text](#skill-text) runs the audit once, with no case, as the audit skill's "When to run it" says for the label. Read each change of the diff against the criteria. A change to what a reader of a skill does, as step 7 of `${CLAUDE_SKILL_DIR}/../shape/SKILL.md` defines it for the mark `factory:light`, is a fail finding with the cause `criterion`. Each other change that no criterion names is a fail finding with the cause `code`.

Then record the verdict as step 8 says, with `none` as its lock.
