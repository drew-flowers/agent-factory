# 0010. Run the check before locking tests

## Context

A builder locked tests that had shellcheck warnings in them, so the check could never pass, and the tests needed an amendment.

## Decision

`lock-tests.sh` runs the check before it commits. It refuses while the results hold a `fail` line for anything but the new tests, or when there are no results. A step of the check that isn't a test writes `fail <step>`, so `lock-tests.sh` sees it.

## Options rejected

- **Ask the builder to run the check first:** the builder did, by hand, and missed a warning.
- **Require each new test to fail:** a test that guards against a regression can pass.

## Consequences

- Locking takes as long as the check.
- A broken step elsewhere in the repo blocks locking until someone fixes it.

## Status

Accepted. Superseded in part by 0097: the run before the lock takes only the tests of the lock.
