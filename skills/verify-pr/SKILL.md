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

1. **Read the requirement.** Get the issue number from the PR's `Closes #N`, then read the issue, and the specs and ADRs that its `## Docs` section names. Read them from the PR's base branch, not from the PR's head, so the PR can't change the docs that judge it. `<base>` is `gh api "repos/{owner}/{repo}/pulls/<PR>" --jq .base.ref`. Run `git fetch origin <base>`, then read each one with `git show origin/<base>:<path>`. If the issue has no `## Docs` section, read the docs index there, and only the docs the issue needs. Then read the review rubric from the base too: `bash ${CLAUDE_SKILL_DIR}/tools/review.sh <base>` prints the base's `REVIEW.md`. If it prints nothing, the base has none: use `${CLAUDE_SKILL_DIR}/../shape/templates/REVIEW.md`. Judge by that rubric, never by the `REVIEW.md` of the PR's head.
2. **Check out the PR's exact commit:** `git fetch --tags origin "+refs/pull/<PR>/head:refs/factory/pr-<PR>" && git switch --detach refs/factory/pr-<PR>`, then record `git rev-parse HEAD`.
3. **Run `.factory/check.sh .`** and read the result yourself. Don't accept a claim that it passed.
4. **Test each acceptance criterion.** If the issue has the label `factory:no-lock`, it has no locked tests: its criteria are evals and human checks, and [An issue with no lock](#an-issue-with-no-lock) says how to judge them, in place of this step. Otherwise, find evidence that it holds: a test that really exercises it, or run the product as the project's `CLAUDE.md` describes and observe it. Look for tests that pass without proving the criterion, such as ones that assert too little or mock the behaviour under test. When a criterion names a class of input, such as "non-numeric" or "invalid", probe the whole class in this round. Find its hostile members in the criterion, the docs that the issue names, and the rules in the rubric from step 1. Those rules can list the project's hostile inputs. Then add the members that follow from the language and from the source of the value. Text from a command line has edges that a value from a parser doesn't, and the reverse. Text that your code reads as raw bytes from a command line, a file, the environment or a network can hold bytes that aren't valid UTF-8, control characters such as NUL, newline, tab and escape, and a value that is empty or very long: cover these, in any language. A value that a parser has already decoded reaches the code as a typed object, such as a number, a string or a list, so those byte-level cases can't reach it. For such a value, cover the edges of the types the parser can return instead, and add no byte-level case: not even a string with a NUL or a newline, because the project's own rules for that value decide which strings matter. A list of edges from another kind of project isn't this class's edges, and a case that can't reach the code shows nothing. Report every failure you find, not just the first, so the builder can fix them all in one round. List what you probed, so the next round doesn't have to repeat it.

   A property criterion ("for every <input> in <class>, <rule> holds") needs a test that generates inputs from that class with a fixed seed. If the criterion names a seed, the test uses it. The test also covers each edge that the criterion names. Read how the test seeds its generator, and find the default of that generator. A generator with no seed, or with a seed from the time, the process or another value that changes between runs, checks other inputs on each run. Then a failure doesn't repeat. That's a fail finding with the cause `test`, even when the test passes. A budget criterion needs its fixture and its measurement in `ACCEPTANCE_DIR`, where the lock holds them.

   For a `type:bug` issue, also show the bug was real. Run the locked tests against the base the PR started from, and fail the PR if they pass there or don't build. Only lock tags on origin count. A tag that only this clone has could be stale, or someone could have made it here by hand. So fetch them into refs of your own, and list the amendments by their plain names, such as `acceptance/<N>.1`:

   ```bash
   git fetch -q --no-tags --prune --refmap= origin '+refs/tags/acceptance/*:refs/factory/locks/acceptance/*'
   git for-each-ref --format='%(refname:lstrip=3)' 'refs/factory/locks/acceptance/<N>.*'
   ```

   `<latest lock>` is the amendment with the highest number in that list, or `acceptance/<N>` if the list is empty. Check out its tests into the base, and run the check there:

   ```bash
   git worktree add --detach /tmp/base-<PR> "$(git merge-base origin/<base> HEAD)"
   git -C /tmp/base-<PR> checkout refs/factory/locks/<latest lock> -- <ACCEPTANCE_DIR>
   bash .factory/check.sh /tmp/base-<PR>; git worktree remove --force /tmp/base-<PR>
   ```

   The failures should be the new tests' assertions, showing the symptom in the issue's Reproduction.
5. **Judge any amended tests.** For an issue with no lock, skip this step. The tests are locked by the lock tag `acceptance/<N>`, and each fix to them by a lock tag `acceptance/<N>.1`, then `.2`. Only tags on origin count: a branch of the same name isn't a lock, and neither is a tag that only this clone has. That tag could be stale, or someone could have made it here by hand. So fetch origin's lock tags into refs of your own, and read only those. The fetch replaces any refs that an earlier fetch left there. Then list the amendments by their plain names, such as `acceptance/<N>.1`:

   ```bash
   git fetch -q --no-tags --prune --refmap= origin '+refs/tags/acceptance/*:refs/factory/locks/acceptance/*'
   git for-each-ref --format='%(refname:lstrip=3)' 'refs/factory/locks/acceptance/<N>.*'
   ```

   For each amendment `<k>`, read the reason in the issue's `factory-lock:` comment for it, or in its commit message (`git log -1 --format=%B refs/factory/locks/acceptance/<N>.<k>`), and read the change (`git diff refs/factory/locks/acceptance/<N> refs/factory/locks/acceptance/<N>.<k> -- <ACCEPTANCE_DIR>`). Fail if an amended test asserts less than its criterion requires, or was bent to fit the code. A fix that keeps the assertions and repairs the mechanics, such as disposal, setup or a build error, is fine.
6. **Read the diff** (`gh api "repos/{owner}/{repo}/pulls/<PR>" -H "Accept: application/vnd.github.diff"`) for correctness only, and judge it by the rubric from step 1. Report only what the rubric counts as a finding.
7. **Record the verdict** as a PR comment, with this exact line, on a line of its own, using the commit from step 2. Other lines may follow it, such as a footer:

   ```
   factory-verdict: <pass|fail|human> <full-commit-sha> <lock>
   ```

   `<lock>` is the newest lock on origin that you judged: the latest amendment from step 5, or `acceptance/<N>` if there is none. For an issue with no lock, `<lock>` is `none`.

   Above the verdict line, list each criterion with its evidence and any findings with a file and line.

   - **pass**: every criterion is proven and nothing blocks it.
   - **fail**: a criterion isn't met, or there's a real bug. Say exactly what's wrong, as the rubric asks of a finding.
   - **human**: it may be fine, but you can't prove it, for example when it depends on taste or feel, when you suspect a fault that no command or test shows, or when the issue has a human check. List each check that a person must make, and what they must see.

   A fail verdict names a cause for each finding, so that a cause that comes up again can become a rule. Its comment holds one line `factory-cause: <cause>` for each finding, each on a line of its own, before the verdict line. The causes:

   - `criterion`: the criterion was unclear or wrong.
   - `test`: a locked test or an eval was wrong or weak.
   - `check`: a tool could have caught it, such as a compiler setting, an analyzer rule or a step in the check.
   - `code`: a plain fault in the code.
   - `tooling`: CI or the environment.

   A pass or a `human` verdict holds no `factory-cause:` line.

   Post with `gh api "repos/{owner}/{repo}/issues/<PR>/comments" -F body=@<file>`.

8. **Return** the verdict and findings to whoever asked. Don't fix anything yourself: the verifier and the builder stay separate.

When you can't prove a criterion, the answer is `human`, never `pass`. The gate may merge on your word with nobody reading the code.

## An issue with no lock

An issue labelled `factory:no-lock` changes only prose, such as a skill's text. A test that finds a phrase would prove only that the phrase is there, so its criteria are evals and human checks. An eval is a scenario in `<EVALS_DIR>/<skill>/<scenario>/`. Its `prompt.md` is the first message to the agent, and its `setup.sh` builds the fixture. Its `rubric.md` has one line for each thing that the agent must or must not do. A `replies.md`, if there is one, holds the owner's replies. `EVALS_DIR` is a setting in `.factory/config`, `evals` by default. Nothing locks the evals, so you judge them, as you judge an amended test.

- **The files.** The PR may change only Markdown files and files in `EVALS_DIR`, and none in `ACCEPTANCE_DIR`. Any other file is a fail finding: the issue needs locked tests.
- **Each eval against its criterion, before you run it.** Each eval criterion needs its scenario. Read its `setup.sh`: it must set up the case that the criterion gives, and give the agent no real GitHub, only a fake `gh` in `$EVAL_BIN`. Read each rubric line against the criterion. A part of the criterion that no line checks is a fail finding. So is a rubric line that an agent which ignored the skill would also pass. So is a line that asks whether the agent said a phrase, or that checks something other than what the criterion says. Quote each such line, with its file and line number. An eval that passed before the change, as the PR body may say, isn't weak for that alone: when the old skill already did what the criterion asks, a line that checks what the criterion says stands. Note it in the verdict comment, as the PR body does.
- **Run the evals** with the runner in the PR's checkout, from the checkout's root, with the default number of runs: `bash skills/verify-pr/tools/eval.sh <scenario folder>...`. The runner gives the agent under test the skills of the checkout that it runs from, so only a runner inside the PR's checkout tests the PR's skills. Never run `${CLAUDE_SKILL_DIR}/tools/eval.sh` where it is: it loads this plugin's skills, not the PR's, and its result says nothing about the PR. If the checkout has no runner of its own, copy `${CLAUDE_SKILL_DIR}/tools/eval.sh` to `skills/verify-pr/tools/eval.sh` in the checkout, run that copy, and delete it afterwards. If the skills that the evals run aren't in the checkout's `skills/` folder, no runner can load them: give `human`, and say why. In the verdict comment, give the runner's path and the checkout whose skills it loaded. Read its output yourself. It prints a line `eval: <pass|fail> <skill>/<scenario> <passed>/<runs>` for each scenario, then each failed rubric line with the grader's reason.
- **For a `type:bug` issue,** the evals must reproduce the bug: run them on the base as well. Make a worktree of the base that the PR started from. Copy the PR's `EVALS_DIR` into it, and a runner as above if the base has none, and run the runner in that worktree. A scenario that passes on the base hasn't reproduced the bug: fail the PR.
- **Human checks.** Don't try to pass one. List each in the verdict comment, with what the owner does and what they must see.

Then the verdict, with `none` as its lock:

- **fail** when a scenario fails any run. Give a finding for each failed rubric line, with the grader's reason.
- **fail** when you found a weak eval, or a file that the PR may not change.
- **fail** when the runner exits 2 because of a scenario, such as a `setup.sh` that fails. If the cause is your own environment, such as a machine where the runner refuses to start, fix it, or give `human` and say why.
- **human** when every eval passes in every run, and the issue has human checks.
- **pass** when every eval passes in every run, and the issue has no human check.
