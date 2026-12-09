# 0006. Use the test-lock hook for early feedback only

## Context

A hook can stop a builder from editing a locked test. #24 tried to make the hook also read `git` commands, to protect the locks. A hook that reads command text can't see every way to write a command, and #24's PR failed verification five times.

## Decision

The test-lock hook stops edits to locked test files, with a tool or with a shell command such as `rm` or `git checkout`. It doesn't read commands that change tags. The gate is what enforces the lock.

## Options rejected

- **A hook that reads `git` commands:** it can't cover every command, and a criterion with no bound can't be verified.

## Consequences

- A builder who gets past the hook still fails at the gate.
- `/shape` bounds criteria over every possible input, a lesson from #24.

## Status

Superseded by [0040](0040-the-test-lock-hook-judges-only-tools.md).
