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
4. **Test each acceptance criterion.** If the issue has the label `factory:no-lock`, it has no locked tests: its criteria are lazy readings and human checks, and [An issue with no lock](#an-issue-with-no-lock) says how to judge them, in place of this step. Otherwise, find evidence that it holds: a test that really exercises it, or run the product as the project's `CLAUDE.md` describes and observe it. Look for tests that pass without proving the criterion, such as ones that assert too little or mock the behaviour under test. When a criterion names a class of input, such as "non-numeric" or "invalid", probe the whole class in this round. Find its hostile members in the criterion, the docs that the issue names, and the rules in the rubric from step 1. Those rules can list the project's hostile inputs. Then add the members that follow from the language and from the source of the value. Text from a command line has edges that a value from a parser doesn't, and the reverse. Text that your code reads as raw bytes from a command line, a file, the environment or a network can hold bytes that aren't valid UTF-8, control characters such as NUL, newline, tab and escape, and a value that is empty or very long: cover these, in any language. A value that a parser has already decoded reaches the code as a typed object, such as a number, a string or a list, so those byte-level cases can't reach it. For such a value, cover the edges of the types the parser can return instead, and add no byte-level case: not even a string with a NUL or a newline, because the project's own rules for that value decide which strings matter. A list of edges from another kind of project isn't this class's edges, and a case that can't reach the code shows nothing. Report every failure you find, not just the first, so the builder can fix them all in one round. List what you probed, so the next round doesn't have to repeat it.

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
6. **Audit the skill text** that the PR changes, whatever the issue's labels, as [Skill text](#skill-text) says.
7. **Read the diff** (`gh api "repos/{owner}/{repo}/pulls/<PR>" -H "Accept: application/vnd.github.diff"`) for correctness only, and judge it by the rubric from step 1. Report only what the rubric counts as a finding.
8. **Record the verdict** as a PR comment, with this exact line, on a line of its own, using the commit from step 2. Other lines may follow it, such as a footer:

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
   - `test`: a locked test or a lazy-reading case was wrong or weak.
   - `check`: a tool could have caught it, such as a compiler setting, an analyzer rule or a step in the check.
   - `code`: a plain fault in the code.
   - `tooling`: CI or the environment.

   A pass or a `human` verdict holds no `factory-cause:` line.

   Post with `gh api "repos/{owner}/{repo}/issues/<PR>/comments" -F body=@<file>`.

9. **Return** the verdict and findings to whoever asked. Don't fix anything yourself: the verifier and the builder stay separate.

When you can't prove a criterion, the answer is `human`, never `pass`. The gate may merge on your word with nobody reading the code.

## Skill text

A skill's text follows the standards for editing skills in `${CLAUDE_SKILL_DIR}/../audit/standards.md`. Audit the PR's changes to skill text as `${CLAUDE_SKILL_DIR}/../audit/SKILL.md` says. Run this plugin's `${CLAUDE_SKILL_DIR}/../audit/tools/audit.sh`, never a copy in the PR's checkout, so the PR can't change the audit that judges it. Run it from the root of the PR's checkout, so it reads the PR's text and cases. Take the changed parts from the diff. Before you run a case, read it: its `## State` must set up the state that its `## Criterion` gives. Put each `audit:` line in the verdict comment. Then:

- Each finding that the PR body doesn't quote is a fail finding, with the cause `code`, because the skill's text is the product.
- For each finding that the PR body quotes with a reason, read the quoted words against the standard that the finding names. If the reason doesn't hold, the finding is a fail finding, with the cause `code`. If it holds, the comment lists the finding and the reason for the owner. That finding makes the verdict `human`, never `pass`, so the owner judges it.
- A case whose state doesn't set up its criterion's state is a fail finding, with the cause `test`.
- When `audit.sh` exits 2, post no verdict. Return that `audit.sh` exited 2, and the reason that it printed: the issue waits.

## An issue with no lock

A lazy reading names a case, as `${CLAUDE_SKILL_DIR}/../audit/SKILL.md` says. Nothing locks the cases, so you judge them, as step 5 judges an amended test.

- **The files.** The PR may change only Markdown files and files in `EVALS_DIR`, and none in `ACCEPTANCE_DIR`. Any other file is a fail finding: the issue needs locked tests.
- **Each lazy reading.** Each lazy-reading criterion needs its case file, with the criterion's state and what the criterion says the reader does. A criterion with no case, or a case that says less than its criterion, is a fail finding with the cause `test`. [Skill text](#skill-text) runs the audit with each case.
- **Human checks.** Don't try to pass one. List each in the verdict comment, with what the owner does and what they must see.

Then the verdict, with `none` as its lock. If an audit of [Skill text](#skill-text) exited 2, there is no verdict, as that section says. Otherwise:

- **fail** when [Skill text](#skill-text) or this section gives a fail finding.
- **human** when there is no fail finding, and the issue has human checks or [Skill text](#skill-text) lists a finding for the owner.
- **pass** when there is no fail finding, the issue has no human check, and [Skill text](#skill-text) lists no finding for the owner.
