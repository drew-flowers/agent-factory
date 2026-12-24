# The test lock

A builder writes an issue's acceptance tests from its criteria before any code, then locks them. After that, a builder may change them only by two amendments that the verifier judges. The owner's merge can also change one: in an approval PR (ADR 0052), in a refactor (ADR 0076), or in a PR into the trunk before an issue starts (ADR 0027).

## Intent

### Core

Locked tests keep the code in line with the specs. Each one tests a criterion that the owner approved, it comes before the code, and the code can't move it to fit. When a spec changes, the shaping process retires or replaces the locked tests that the old spec needed. The quantity that matters: places where the code and an approved spec disagree, and no locked test fails.

### Derived from the core

- The tests prove the criteria the owner approved, so the code can't move them to fit.
- The tests come before the code, and the branch's history shows it.
- The lock uses the tool built for the job, a git tag, rather than a workaround that needs its own protection.
- A builder in a cloud session locks its tests with no step from the owner.

## Behaviour

- A lock is a tag: `acceptance/<N>` for the first lock, and `acceptance/<N>.<k>` for each amendment. See [ADR 0005](../adrs/0005-locks-are-tags-made-by-a-workflow.md).
- Before the builder locks its tests, it checks each new test against the project's rules for tests in `REVIEW.md`. Examples are no probe and no duplicate of a locked test. The builder fixes each test that breaks a rule. See [ADR 0056](../adrs/0056-check-the-rules-for-tests-before-the-lock.md).
- `lock-tests.sh` runs the check first, and refuses while anything fails but the new tests. It sets `FACTORY_ONLY_TESTS` to the test files that the lock adds or changes, in place of a value from the caller's shell. When the lock adds or changes no test file, such as an amendment that changes only a helper, it runs the whole check. See [ADR 0097](../adrs/0097-name-the-only-tests-to-run.md). This also holds for tests that are already in a commit, unless the issue already has the request for the lock of that commit. See [ADR 0010](../adrs/0010-check-before-locking.md) and [ADR 0085](../adrs/0085-check-the-tests-before-each-request-for-a-lock.md).
- `lock-tests.sh` runs only on an `issue-<N>-...` branch, and refuses when the tests in `ACCEPTANCE_DIR` didn't change. `FACTORY_LOCK_WAIT` must be a whole number of seconds.
- `lock-tests.sh --amend "<reason>"` unlocks locked tests that are wrong, so the builder can fix them and lock them again. It refuses when nothing is locked yet, when the tests are already unlocked, and after two amendments. Then step 7 of `work-issue` decides, and says when to escalate. The next lock becomes `acceptance/<N>.<k>`, and its comment holds the reason.
- Then it commits the tests, pushes the issue branch, and posts `factory-lock: <commit>` on the issue. For an amendment, the comment also holds the reason. It always locks through a comment, even on the owner's own computer.
- The factory-lock workflow runs on issue comments, so GitHub runs the default branch's copy. It checks that the comment's author has write access, that the commit exists on origin, and that the tag doesn't exist yet. Then it creates the tag. It never moves a tag.
- For a first lock, the workflow also checks that the tests come first. The commit must be one commit on top of the branch that the issue's PR targets, and it must only add files in `ACCEPTANCE_DIR`. If not, the workflow refuses and makes no tag, so the builder can start the branch again from the base. See [ADR 0021](../adrs/0021-first-lock-is-the-first-commit.md).
- `lock-tests.sh` refuses a first lock before it commits anything, when the branch already has a commit that the base lacks.
- On a rerun, `lock-tests.sh` uses a lock commit that is already on the branch only when that commit only adds files in `ACCEPTANCE_DIR`. Otherwise it refuses before it pushes or comments.
- If the workflow refuses, it replies with the reason, and `lock-tests.sh` exits 1 and prints it. A refusal that says to start the branch again from the base is the builder's to fix. `lock-tests.sh` then prints the push that replaces the old branch on origin. Any other refusal goes to step 7 of `work-issue`, which says when to escalate. If no tag and no reply appear within 3 minutes, `lock-tests.sh` warns and carries on. The gate refuses the PR until the tag exists. A later run of `lock-tests.sh` then asks for that lock again, even after code commits. It does so when the branch's first commit is the issue's lock commit.
- A tag that the owner creates by hand and pushes to origin counts as a lock. That's the way round a broken workflow. A tag that isn't on origin is no lock. See [ADR 0015](../adrs/0015-gate-reads-locks-from-origin.md).
- The gate catches the rest: a lock that adds no tests, a first lock that came after code, and a third amendment. It also catches a locked test changed after locking. See [The gate](merge-gate.md).
- An issue that changes only prose has the label `factory:no-lock`, and no lock. Its criteria are named changes and human checks, which the verifier reads and lists. See [skill changes](skill-changes.md).
- The verifier names the newest lock that it judged in its verdict. An amendment that comes after the verdict needs a new verdict. See [ADR 0016](../adrs/0016-verdict-names-its-lock.md).
- The test-lock hook stops the Write and Edit tools from changing a locked test. It doesn't read shell commands, and the gate catches a change that a command makes. It gives early feedback only. See [ADR 0040](../adrs/0040-the-test-lock-hook-judges-only-tools.md).
- When a PR from an `issue-<N>-...` branch merges, the clean-up workflow deletes that branch. The step that deleted the lock branches of milestone 1 goes, because none are left.
- The workflow's checks live in a script that the workflow runs, so tests can run it with the fake `gh`.
- `setup.sh` installs both workflows in a project.
- On a public repo, Actions cost nothing. On a private repo, each lock uses about one minute of the plan's Actions allowance.

## Out of scope

- A ruleset that protects the tags. A normal push never moves a tag, but someone with push rights can move one by hand.
- Protecting the shared test helpers that locked tests call. See [ADR 0004](../adrs/0004-shared-test-helpers-are-not-locked.md).
