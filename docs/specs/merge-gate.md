# The gate

`merge-gate.sh` decides with fixed rules whether a PR can merge. It refuses, sends the PR to the owner, or merges it.

## Intent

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
- The gate refuses unless every locked test has a `pass` line. If the check writes no results, the gate refuses.
- `ACCEPTANCE_TESTS` in `.factory/config` is a regex for which locked files are tests, so fixtures need no result. By default, every locked file is a test.
- A step of the check that isn't a test, such as shellcheck, writes `fail <step>` when it fails. The gate ignores those lines.

### The lock

- The gate reads the lock tags from origin each time it runs. A tag that only the clone has isn't a lock, and a tag that the clone has at another commit doesn't count. See [ADR 0015](../adrs/0015-gate-reads-locks-from-origin.md).
- The gate refuses a PR with no lock, with a first lock that adds no tests, or with a third amendment. It refuses a PR with a locked test that differs from the newest lock.
- The gate refuses a PR unless its first lock came before the code. The first lock's commit must be one commit on top of the base branch, and it must change only files in `ACCEPTANCE_DIR`. See [ADR 0018](../adrs/0018-first-lock-sits-on-the-base.md).

### The verdict

- A verdict is a line of its own in a PR comment: `factory-verdict: <pass|fail|human> <commit> <lock>`. `<lock>` is the newest lock tag that the verifier judged, such as `acceptance/12.1`. A line with no lock isn't a verdict.
- The gate uses the newest verdict for the PR's head. It refuses when that verdict names any lock but the newest one on origin. See [ADR 0016](../adrs/0016-verdict-names-its-lock.md).
- A verdict for an earlier head counts only when the patch is the same byte for byte, white space included. A rebase that only moves the base keeps the verdict. This needs git 2.39 or later. With an older git, no verdict carries over. See [ADR 0017](../adrs/0017-verdict-carries-to-the-same-bytes.md).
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
- The PR changes more lines than `MAX_LINES`, not counting paths that match `IGNORE_SIZE`.

## Out of scope

- Telling the verifier's verdict from one that someone else posted.
- Waiting for CI. The builder does that.
- Code that a builder wrote before the tests but didn't commit. The gate reads only the history.
