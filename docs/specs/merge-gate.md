# The gate

`merge-gate.sh` decides with fixed rules whether a PR can merge. It refuses, sends the PR to the owner, or merges it.

## Intent

### Core

The gate merges a PR only on a pass that something proved. Every locked test ran and passed, CI passed on the PR's head, and a verdict covers the patch that merges. It decides by fixed rules that the PR can't change. The quantity that matters: PRs that merge on an unproven pass, which must be none. The other measure is good PRs that the gate holds back.

### Derived from the core

- No PR merges on a pass that nobody proved: every locked test ran and passed, and CI passed on the PR's head.
- A PR can't change the rules that judge it.
- No PR merges round the lock. Only a lock on origin counts, the tests come before the code, and the verdict covers the tests and the patch that merge.
- While CI runs, the builder watches it through to the merge, rather than treating "CI still running" as a fault.

## Behaviour

### Where the rules come from

- The gate runs from the trunk's copy of itself, never from the PR under review. See [ADR 0003](../adrs/0003-gate-runs-from-the-trunk.md).
- It reads `.factory/config` and `.factory/check.sh` from the trunk. Settings in the caller's shell don't count.
- It runs the check without the Git Bash settings that it sets for its own `git` calls.

### Proof of a pass

- The gate gives the check a file path in `FACTORY_RESULTS`, outside the checkout. The check writes one line per test file: `pass <path>` or `fail <path>`. A `fail` line beats a `pass` line. See [ADR 0007](../adrs/0007-check-reports-each-test.md).
- A path in the results file is relative to the checkout root, such as `test/acceptance/5.test.sh`.
- A test file gets a `pass` line only if every test in it ran and passed.
- The gate refuses unless every locked test has a `pass` line. If the check writes no results, the gate refuses.
- `ACCEPTANCE_TESTS` in `.factory/config` is a regex for which locked files are tests, so fixtures need no result. By default, every locked file is a test.
- A step of the check that isn't a test, such as shellcheck, writes `fail <step>` when it fails. The gate ignores those lines.

### The lock

- The gate reads the lock tags from origin each time it runs. A tag that only the clone has isn't a lock, and a tag that the clone has at another commit doesn't count. See [ADR 0015](../adrs/0015-gate-reads-locks-from-origin.md).
- The gate refuses a PR when a lock tag of its issue on origin doesn't lead to a commit. An annotated tag that points to a commit counts as a commit.
- The gate refuses a PR with no lock, except as [An issue with no lock](#an-issue-with-no-lock) says. It refuses a PR with a first lock that adds no tests, or with a third amendment. It refuses a PR with a locked test that differs from the newest lock.
- The gate refuses a PR unless its first lock came before the code. The first lock's commit must be one commit on top of the base branch, and it must change only files in `ACCEPTANCE_DIR`. The first commit of the PR's branch must be that commit, or a commit with the same patch, compared as for a verdict below. See [ADR 0021](../adrs/0021-first-lock-is-the-first-commit.md).

### An issue with no lock

An issue that changes only prose has no locked tests. Its criteria are lazy readings and human checks. See [skill changes](skill-changes.md).

- The gate accepts a PR with no lock only when its issue has the label `factory:no-lock`, and origin has no lock tag of the issue. If the issue has a lock tag, the rules of the lock apply, whatever its labels.
- Every file that the PR changes, adds or removes must be a Markdown file or a file in `EVALS_DIR`. The gate reads `EVALS_DIR` from the trunk's `.factory/config`, as it reads the other settings. No file may be in `ACCEPTANCE_DIR`. Any other file makes the gate refuse, and the reason names the file and says that the issue needs locked tests. `EVALS_DIR` is a setting in `.factory/config`, `evals` by default.
- For such an issue, the newest lock is `none`, and the verdict names it: `factory-verdict: <pass|fail|human> <commit> none`. The rules of [The verdict](#the-verdict) apply with `none` in place of a tag.
- `/shape` gives an issue the label `factory:no-lock` when the owner approves its criteria. `setup.sh` creates the label.
- The gate sends the PR to the owner, or flags it in a milestone, with the reason "issue #N has no locked tests".
- The other rules apply as for any PR: the check passes, CI passes, and the owner's rules below.

### The verdict

- A verdict is a line of its own in a PR comment: `factory-verdict: <pass|fail|human> <commit> <lock>`. `<lock>` is the newest lock tag that the verifier judged, such as `acceptance/12.1`, or `none` for [an issue with no lock](#an-issue-with-no-lock). A line with no lock isn't a verdict.
- The gate uses the newest verdict for the PR's head. It refuses when that verdict names any lock but the newest one on origin. So it refuses a verdict that names `none` for an issue with a lock tag. See [ADR 0016](../adrs/0016-verdict-names-its-lock.md).
- A verdict for an earlier head counts only when the two patches, with each changed file whole, are the same byte for byte. White space counts. A rebase onto a base that changed none of the PR's files keeps the verdict. This needs git 2.39 or later. With an older git, no verdict carries over. See [ADR 0020](../adrs/0020-verdict-carries-to-the-same-files.md).
- The gate trusts any verdict comment that passes these rules. See [ADR 0008](../adrs/0008-gate-trusts-any-verdict.md).

### CI

- The gate reads the check runs on the head commit. A run that ended any way but success, neutral or skipped makes it refuse. A run still queued or in progress makes it refuse with "CI still running". A repo with no CI passes this rule. See [ADR 0009](../adrs/0009-builder-waits-for-ci.md).
- The gate never waits. The builder waits with `ci-wait.sh`, then runs the gate again.

### What goes to the owner

Into the trunk, these rules send a PR to the owner. Into a milestone branch, the PR merges and the gate flags the rule for the milestone review:

- `AUTO_MERGE` is off (into the trunk only).
- The issue isn't `risk:low`, or is `risk:high`.
- The PR touches a path that matches `PROTECTED`.
- The PR touches the docs: a file under `SPECS_DIR` or `ADRS_DIR`, or the index or the roadmap in `DOCS_DIR`.
- The PR changes more lines than `MAX_LINES`, not counting paths that match `IGNORE_SIZE` or files in `ACCEPTANCE_DIR`. See [ADR 0030](../adrs/0030-issues-sized-by-behaviour.md).
- The PR adds a line that matches `SUPPRESSIONS`, a regex in `.factory/config` for a line that silences a tool, such as `shellcheck disable`. An empty `SUPPRESSIONS` turns this rule off. See [rules](rules.md).
- The PR adds a Markdown file outside `DOCS_DIR` and `EVALS_DIR`. A changed Markdown file doesn't count.
- The PR's issue has no locked tests. See [An issue with no lock](#an-issue-with-no-lock).

### After the merge

- After it merges a PR, the gate removes `factory:review`, adds the flags and closes the issue. If any of these calls fails, the gate names each failed call and exits 1.
- The gate, run on a PR that is already merged, makes the calls that are left and prints `GATE: ALREADY MERGED`. It applies no other rule.
- The gate's fetches take no tags. It reads the lock tags from origin by itself.

## Out of scope

- Telling the verifier's verdict from one that someone else posted.
- Waiting for CI. The builder does that.
- Code that a builder wrote before the tests but didn't commit. The gate reads only the history.
- A builder that sets out to beat the gate. An example is a change to the gate's clone, or to the check's results file, while the gate runs. The factory spends effort on a guard in proportion to the evidence of the fault, as [the factory](factory.md) says. See [ADR 0019](../adrs/0019-guard-against-mistakes-not-attacks.md).
