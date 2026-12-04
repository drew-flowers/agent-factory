# The gate

`merge-gate.sh` decides with fixed rules whether a PR can merge. It refuses, sends the PR to the owner, or merges it.

## Intent

- No PR merges on a pass that nobody proved: every locked test ran and passed, and CI passed on the PR's head.
- A PR can't change the rules that judge it.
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
- The gate trusts any verdict comment for the PR's head. See [ADR 0008](../adrs/0008-gate-trusts-any-verdict.md).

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
