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

1. **Read the requirement.** Get the issue number from the PR's `Closes #N`, then read the issue, and the specs and ADRs that its `## Docs` section names. Read them from the PR's base branch, not from the PR's head, so the PR can't change the docs that judge it. `<base>` is `gh api "repos/{owner}/{repo}/pulls/<PR>" --jq .base.ref`. Run `git fetch origin <base>`, then read each one with `git show origin/<base>:<path>`. If the issue has no `## Docs` section, read the docs index there, and only the docs the issue needs.
2. **Check out the PR's exact commit:** `git fetch --tags origin "+refs/pull/<PR>/head:refs/factory/pr-<PR>" && git switch --detach refs/factory/pr-<PR>`, then record `git rev-parse HEAD`.
3. **Run `.factory/check.sh .`** and read the result yourself. Don't accept a claim that it passed.
4. **Test each acceptance criterion.** Find evidence that it holds: a test that really exercises it, or run the product as the project's `CLAUDE.md` describes and observe it. Look for tests that pass without proving the criterion, such as ones that assert too little or mock the behaviour under test. When a criterion names a class of input, such as "non-numeric" or "invalid", probe the whole class in this round: bytes that aren't valid UTF-8, NUL and control characters, whitespace, signs, leading zeros, decimals, overflow, an unreadable file. Report every failure you find, not just the first, so the builder can fix them all in one round. List what you probed, so the next round doesn't have to repeat it.

   For a `type:bug` issue, also show the bug was real. Run the locked tests against the base the PR started from, and fail the PR if they pass there or don't build. Only lock tags on origin count (ADR 0015), so fetch them into refs of your own, and list the amendments by their plain names, such as `acceptance/<N>.1`:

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
5. **Judge any amended tests.** The tests are locked by the lock tag `acceptance/<N>`, and each fix to them by a lock tag `acceptance/<N>.1`, then `.2`. Only tags on origin count: a branch of the same name isn't a lock, and neither is a tag that only this clone has (ADR 0015). So fetch origin's lock tags into refs of your own, and read only those. The fetch replaces any refs that an earlier fetch left there. Then list the amendments by their plain names, such as `acceptance/<N>.1`:

   ```bash
   git fetch -q --no-tags --prune --refmap= origin '+refs/tags/acceptance/*:refs/factory/locks/acceptance/*'
   git for-each-ref --format='%(refname:lstrip=3)' 'refs/factory/locks/acceptance/<N>.*'
   ```

   For each amendment `<k>`, read the reason in the issue's `factory-lock:` comment for it, or in its commit message (`git log -1 --format=%B refs/factory/locks/acceptance/<N>.<k>`), and read the change (`git diff refs/factory/locks/acceptance/<N> refs/factory/locks/acceptance/<N>.<k> -- <ACCEPTANCE_DIR>`). Fail if an amended test asserts less than its criterion requires, or was bent to fit the code. A fix that keeps the assertions and repairs the mechanics, such as disposal, setup or a build error, is fine.
6. **Read the diff** (`gh api "repos/{owner}/{repo}/pulls/<PR>" -H "Accept: application/vnd.github.diff"`) for correctness only: bugs, missed failure cases, changes outside the issue. Skip style. A reviewer told to find problems always finds something, and fixing every remark adds needless code. Report only what would make the product wrong.
7. **Record the verdict** as a PR comment, with this exact line, on a line of its own, using the commit from step 2. Other lines may follow it, such as a footer:

   ```
   factory-verdict: <pass|fail|human> <full-commit-sha> <lock>
   ```

   `<lock>` is the newest lock on origin that you judged: the latest amendment from step 5, or `acceptance/<N>` if there is none.

   Above the verdict line, list each criterion with its evidence and any findings with a file and line.

   - **pass**: every criterion is proven and nothing blocks it.
   - **fail**: a criterion isn't met, or there's a real bug. Say exactly what's wrong.
   - **human**: it may be fine, but you can't prove it, for example when it depends on taste or feel. Say what a person should check.

   A fail verdict names a cause for each finding, so that a cause that comes up again can become a rule. Its comment holds one line `factory-cause: <cause>` for each finding, each on a line of its own, before the verdict line. The causes:

   - `criterion`: the criterion was unclear or wrong.
   - `test`: a locked test was wrong or weak.
   - `check`: a tool could have caught it, such as a compiler setting, an analyzer rule or a step in the check.
   - `code`: a plain fault in the code.
   - `tooling`: CI or the environment.

   A pass or a `human` verdict holds no `factory-cause:` line.

   Post with `gh api "repos/{owner}/{repo}/issues/<PR>/comments" -F body=@<file>`.

8. **Return** the verdict and findings to whoever asked. Don't fix anything yourself: the verifier and the builder stay separate.

When you can't prove a criterion, the answer is `human`, never `pass`. The gate may merge on your word with nobody reading the code.
