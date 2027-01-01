# The gate

`merge-gate.sh` decides with fixed rules whether a PR can merge. It refuses, sends the PR to the owner, or merges it.

## Intent

### Core

The gate merges a PR only on a pass that something proved. Every locked test ran and passed, CI passed on the PR's head, and a verdict covers the patch that merges. It decides by fixed rules that the PR can't change. The quantity that matters: PRs that merge on an unproven pass, which must be none. The other measure is good PRs that the gate holds back.

### Derived from the core

- No PR merges on a pass that nobody proved: every locked test ran and passed, and CI passed on the PR's head.
- A PR can't change the rules that judge it.
- For what a run of only some tests proves, see [Runs of the check](factory.md#runs-of-the-check).
- No PR merges round the lock. Only a lock on origin counts, the tests come before the code, and the verdict covers the tests and the patch that merge.
- While CI runs, the PR is watched through to the merge. "CI still running" isn't a fault.

## Behaviour

### Where the rules come from

- The gate runs from the trunk's copy of itself, never from the PR under review. See [ADR 0003](../adrs/0003-gate-runs-from-the-trunk.md).
- It reads `.factory/config` and `.factory/check.sh` from the trunk. Settings in the caller's shell don't count.
- It runs the check without the Git Bash settings that it sets for its own `git` calls.
- For the run of the check that the gate makes, see [Runs of the check](factory.md#runs-of-the-check).

### The PR's shape

- The gate refuses a PR that isn't open, or is a draft.
- It refuses when the head that it fetched isn't GitHub's head of the PR. It tries again for a short time first, because GitHub's API can lag just after a push.
- It refuses when the branch is behind its base. The branch must then be rebased.
- It refuses a branch that isn't named `issue-<N>-...`, and a PR whose body doesn't close issue #N. It refuses a PR whose base isn't the issue's branch: `milestone-<M>` for an issue in milestone M, or else the trunk.

### Proof of a pass

- The gate gives the check a file path in `FACTORY_RESULTS`, outside the checkout. The check writes one line per test file: `pass <path>` or `fail <path>`. A `fail` line beats a `pass` line. See [ADR 0007](../adrs/0007-check-reports-each-test.md).
- A path in the results file is relative to the checkout root, such as `test/acceptance/5.test.sh`.
- A test file gets a `pass` line only if every test in it ran and passed.
- The gate refuses unless every locked test that the newest lock has has a `pass` line. An amendment can delete a locked test, and the check can't run a deleted test. If the check writes no results, the gate refuses.
- `ACCEPTANCE_TESTS` in `.factory/config` is a regex for which locked files are tests, so fixtures need no result. By default, every locked file is a test.
- A step of the check that isn't a test, such as shellcheck, writes `fail <step>` when it fails. The gate ignores those lines.

### The lock

- The gate reads the lock tags from origin each time it runs. A tag that isn't on origin, such as a tag that only the clone has, isn't a lock, and a tag that the clone has at another commit doesn't count. See [ADR 0015](../adrs/0015-gate-reads-locks-from-origin.md).
- The gate refuses a PR when a lock tag of its issue on origin doesn't lead to a commit. An annotated tag that points to a commit counts as a commit.
- The gate refuses a PR with no lock, except as [An issue with no lock](#an-issue-with-no-lock) and [A refactor](#a-refactor) say. It refuses a PR with a first lock that adds no tests, or with a third amendment. It refuses a PR with a locked test that differs from the newest lock. It refuses a PR that changes a test in `ACCEPTANCE_DIR` that its issue's locks don't hold, except as [A refactor](#a-refactor) says.
- The gate refuses a PR unless its first lock came before the code. The first lock's commit must be one commit on top of the base branch, and it must change only files in `ACCEPTANCE_DIR`. The first commit of the PR's branch must be that commit, or a commit with the same patch, compared as for a verdict below. See [ADR 0021](../adrs/0021-first-lock-is-the-first-commit.md).
- The gate doesn't check that a first lock only adds tests. `lock-tests.sh` and the lock workflow refuse a first lock that changes an earlier test. See [ADR 0086](../adrs/0086-the-gate-doesnt-check-that-a-first-lock-only-adds-tests.md).

### An issue with no lock

An issue that changes only prose has no locked tests. [Criteria](skill-changes.md#criteria) of skill changes says what its criteria are.

- The gate accepts a PR with no lock for prose only when its issue has the label `factory:no-lock`, and origin has no lock tag of the issue. If the issue has a lock tag, the rules of the lock apply, whatever its labels.
- Every file that the PR changes, adds or removes must be a Markdown file or a file in `EVALS_DIR`. The gate reads `EVALS_DIR` from the trunk's `.factory/config`, as it reads the other settings. No file may be in `ACCEPTANCE_DIR`. Any other file makes the gate refuse, and the reason names the file and says that the issue needs locked tests. `EVALS_DIR` is a setting in `.factory/config`, `evals` by default.
- For such an issue, the newest lock is `none`, and the verdict names it: `factory-verdict: <pass|fail|human> <commit> none`. The rules of [The verdict](#the-verdict) apply with `none` in place of a tag.
- `/shape` gives an issue the label `factory:no-lock` when the owner approves its criteria. `setup.sh` creates the label.
- The gate sends the PR to the owner, or flags it in a milestone, with the reason "issue #N has no locked tests".
- The other rules apply as for any PR: the check passes, CI passes, and the owner's rules below.

### The verdict

- A verdict is a line of its own in a PR comment: `factory-verdict: <pass|fail|human> <commit> <lock>`. `<lock>` is the newest lock tag that the verifier judged, such as `acceptance/12.1`, or `none` for [an issue with no lock](#an-issue-with-no-lock). A line with no lock isn't a verdict.
- The gate uses the newest verdict for the PR's head. It refuses when that verdict names any lock but the newest one on origin. So it refuses a verdict that names `none` for an issue with a lock tag, and an amendment that comes after the verdict needs a new verdict. See [ADR 0016](../adrs/0016-verdict-names-its-lock.md).
- A verdict for an earlier head counts only when the two patches, with each changed file whole, are the same byte for byte. White space counts. A rebase onto a base that changed none of the PR's files keeps the verdict. This needs git 2.39 or later. With an older git, no verdict carries over. See [ADR 0020](../adrs/0020-verdict-carries-to-the-same-files.md).
- The gate trusts any verdict comment that passes these rules. See [ADR 0008](../adrs/0008-gate-trusts-any-verdict.md).

### CI

- The gate reads the check runs on the head commit. A run that ended any way but success, neutral or skipped makes it refuse. A run still queued or in progress makes it refuse with "CI still running". See [ADR 0009](../adrs/0009-builder-waits-for-ci.md).
- A head with no runs passes this rule only when no earlier head of the PR had runs, as in a repo with no CI. If an earlier head had runs, the gate refuses with "no CI ran on the head", and the branch needs a new push.
- The gate never waits. After "CI still running", the next step is to wait with `ci-wait.sh`, then run the gate again. [Roles](factory.md#roles) of the factory says who waits for CI and who rebases.
- `ci-wait.sh <pr>` waits while CI runs on the PR's head, then says how it ended. It exits 0 when every run ended success, neutral or skipped. It also exits 0 when the repo has no active workflow and the head has no runs. It exits 1 when a run ended any other way. It names each such run with its link, so that it can be opened or run again. It exits 2 when runs were still going after `FACTORY_CI_WAIT` seconds. It exits 3 when a setting isn't a whole number of seconds.
- `ci-wait.sh` reports no pass while it waits for runs to start. When no run starts within `FACTORY_CI_START` seconds and an earlier head of the PR had runs, it says that CI didn't start and exits 1.
- `land.sh <pr>` takes a PR from CI to the merge. It waits with `ci-wait.sh`, runs the trunk's copy of the gate, and runs both again while the gate says "CI still running". Its last line names the result and the next step. The results are: merged, refused, CI failed, CI still running, needs the owner, behind its base, and needs a verdict. It never pushes, rebases or verifies. For the trunk's copy of the gate, it takes the whole `skills/work-issue/tools` folder of the trunk, so a gate that is split into several files still runs.

### A refactor

An issue with the label `factory:refactor` changes structure and no behaviour, and has no lock of its own. See [ADR 0076](../adrs/0076-a-refactor-has-no-lock-of-its-own.md).

- The gate accepts its PR with no lock when origin has no lock tag of the issue. The verdict names `none` as its lock.
- The gate refuses unless each test in `ACCEPTANCE_DIR` has a `pass` line.
- When the PR changes no file in `ACCEPTANCE_DIR`, it merges into a milestone branch on a pass, and the gate flags it.
- When the PR changes a file in `ACCEPTANCE_DIR`, the gate sends it to the owner, into a milestone branch too. Only the owner's merge changes a locked test. The builder may change the files that the issue's `## Locked tests` names. The gate refuses a change to a file there that the section doesn't name.

### What goes to the owner

Into the trunk, these rules send a PR to the owner. Into a milestone branch, the PR merges and the gate flags the rule for the milestone review. The one exception is [a refactor](#a-refactor) that changes a file in `ACCEPTANCE_DIR`.

- `AUTO_MERGE` is off (into the trunk only).
- The issue isn't `risk:low`, or is `risk:high`. The flag quotes the lines of the issue's `## Risk` section. A `risk:high` issue with no such section gets a flag that says it names no reason. See [ADR 0048](../adrs/0048-a-flag-names-its-reason.md).
- The PR touches a path that matches `PROTECTED`.
- The PR touches the docs: a file under `SPECS_DIR` or `ADRS_DIR`, or the index or the roadmap in `DOCS_DIR`.
- The PR adds a line that matches `SUPPRESSIONS`, a regex in `.factory/config` for a line that silences a tool, such as `shellcheck disable`. An empty `SUPPRESSIONS` turns this rule off. See [rules](rules.md).
- The PR adds a Markdown file outside `DOCS_DIR` and `EVALS_DIR`. A changed Markdown file doesn't count.
- The PR's issue has no locked tests. See [An issue with no lock](#an-issue-with-no-lock).
- The verdict is `human`: the verifier says that a person must judge the PR. A `human` verdict goes to the gate, as a pass does.
- `PROTECTED` or `SUPPRESSIONS` in `.factory/config` isn't a regex that `grep -E` can read.

Into a milestone branch, the gate also flags each line of the PR body that starts with `factory-choice:`, and the flag quotes the line. Into the trunk, such a line sends nothing to the owner. See [ADR 0050](../adrs/0050-the-three-tests-settle-a-decision.md).

The gate also takes each unrequested rule to the owner. See [unrequested rules](unrequested-rules.md#the-gate).

### After the merge

- After it merges a PR, the gate removes `factory:review`, adds the flags and closes the issue. If any of these calls fails, the gate names each failed call and exits 1.
- The gate, run on a PR that is already merged, makes the calls that are left and prints `GATE: ALREADY MERGED`. It applies no other rule.
- The gate's fetches take no tags. It reads the lock tags from origin by itself.

## Out of scope

- Telling the verifier's verdict from one that someone else posted.
- Waiting for CI in the gate.
- Code that a builder wrote before the tests but didn't commit. The gate reads only the history.
- A builder that sets out to beat the gate. An example is a change to the gate's clone, or to the check's results file, while the gate runs. For the effort that the factory spends on a guard, see [Promises](design.md#promises) of design. See [ADR 0019](../adrs/0019-guard-against-mistakes-not-attacks.md).
