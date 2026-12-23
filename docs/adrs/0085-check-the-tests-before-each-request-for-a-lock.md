# 0085. Check the tests before each request for a lock

## Context

`lock-tests.sh` runs the check before it commits the tests ([ADR 0010](0010-check-before-locking.md)). It also accepts tests that are already in a commit, so that a run that stopped after the commit can go on. On that path, it asked for the lock and ran no check.

A builder can also make that commit by hand. The first locks of #516 and #596 have a commit trailer that the script never writes, so a builder probably made both by hand. The tests of #516 had shellcheck failures, which the check refuses. Both locks needed an amendment.

## Decision

- `lock-tests.sh` runs the check before each request for a lock, also when the tests are already in a commit. This holds for a first lock, for an amendment, and for a lock that the builder asks for again after code commits.
- It skips the check when the issue already has the request for that commit, because an earlier run then checked it.
- When the check fails, the script tells the builder how to undo the commit.

The design is the agent's, and the owner agreed to it.

## Options rejected

- **A separate shellcheck step before the lock:** the check already runs shellcheck. The fault was a path that skipped the check.
- **Refuse each commit made by hand:** the script can't tell such a commit from its own after a run that stopped.

## Consequences

- A rerun after a failed push or a failed comment takes as long as the check.
- A rerun that only waits for the tag runs no check.

## Status

Accepted.
