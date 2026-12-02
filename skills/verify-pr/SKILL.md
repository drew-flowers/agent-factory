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

1. **Read the requirement.** Get the issue number from the PR's `Closes #N`, then read the issue and `SPEC.md`.
2. **Check out the PR's exact commit:** `git fetch --tags origin "+refs/heads/acceptance/*:refs/remotes/origin/acceptance/*" "+refs/pull/<PR>/head:refs/factory/pr-<PR>" && git switch --detach refs/factory/pr-<PR>`, then record `git rev-parse HEAD`.
3. **Run `.factory/check.sh .`** and read the result yourself. Don't accept a claim that it passed.
4. **Test each acceptance criterion.** Find evidence that it holds: a test that really exercises it, or run the product as the project's `CLAUDE.md` describes and observe it. Look for tests that pass without proving the criterion, such as ones that assert too little or mock the behaviour under test. When a criterion names a class of input, such as "non-numeric" or "invalid", probe the whole class in this round: bytes that aren't valid UTF-8, NUL and control characters, whitespace, signs, leading zeros, decimals, overflow, an unreadable file. Report every failure you find, not just the first, so the builder can fix them all in one round. List what you probed, so the next round doesn't have to repeat it.

   For a `type:bug` issue, also show the bug was real. Run the locked tests against the base the PR started from, and fail the PR if they pass there or don't build. `<latest lock>` is the latest amendment from step 5, or `origin/acceptance/<N>` if there is none:

   ```bash
   git worktree add --detach /tmp/base-<PR> "$(git merge-base origin/<base> HEAD)"
   git -C /tmp/base-<PR> checkout <latest lock> -- <ACCEPTANCE_DIR>
   bash .factory/check.sh /tmp/base-<PR>; git worktree remove --force /tmp/base-<PR>
   ```

   The failures should be the new tests' assertions, showing the symptom in the issue's Reproduction.
5. **Judge any amended tests.** `lock-tests.sh` locks the tests with a branch `acceptance/<N>`, and relocks each fix to them as a branch `acceptance/<N>.1`, then `.2`. An issue locked before branches has tags of the same names: for it, write `acceptance/` where the commands below say `origin/acceptance/`. List the amendments with `git for-each-ref --format='%(refname:short)' 'refs/remotes/origin/acceptance/<N>.*' 'refs/tags/acceptance/<N>.*'`. For each amendment `<k>`, read the reason in its commit message (`git log -1 --format=%B origin/acceptance/<N>.<k>`) and the change (`git diff origin/acceptance/<N> origin/acceptance/<N>.<k> -- <ACCEPTANCE_DIR>`). If a tag locked the tests and a branch holds the amendment, compare the two: `git diff acceptance/<N> origin/acceptance/<N>.<k> -- <ACCEPTANCE_DIR>`. Fail if an amended test asserts less than its criterion requires, or was bent to fit the code. A fix that keeps the assertions and repairs the mechanics, such as disposal, setup or a build error, is fine.
6. **Read the diff** (`gh api "repos/{owner}/{repo}/pulls/<PR>" -H "Accept: application/vnd.github.diff"`) for correctness only: bugs, missed failure cases, changes outside the issue. Skip style. A reviewer told to find problems always finds something, and fixing every remark adds needless code. Report only what would make the product wrong.
7. **Record the verdict** as a PR comment, with this exact last line, using the commit from step 2:

   ```
   factory-verdict: <pass|fail|human> <full-commit-sha>
   ```

   Above that line, list each criterion with its evidence and any findings with a file and line.

   - **pass**: every criterion is proven and nothing blocks it.
   - **fail**: a criterion isn't met, or there's a real bug. Say exactly what's wrong.
   - **human**: it may be fine, but you can't prove it, for example when it depends on taste or feel. Say what a person should check.

   Post with `gh api "repos/{owner}/{repo}/issues/<PR>/comments" -F body=@<file>`.

8. **Return** the verdict and findings to whoever asked. Don't fix anything yourself: the verifier and the builder stay separate.

When you can't prove a criterion, the answer is `human`, never `pass`. The gate may merge on your word with nobody reading the code.
