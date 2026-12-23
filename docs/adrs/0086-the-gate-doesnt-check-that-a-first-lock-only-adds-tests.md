# 0086. The gate doesn't check that a first lock only adds tests

## Context

`lock-tests.sh` and the lock workflow refuse a first lock that changes a file that is already in `ACCEPTANCE_DIR` at the base. The gate has no such rule. So a lock tag that a person makes by hand can let a PR change the locked test of another issue.

## Decision

The gate stays as it is, and its spec says what it doesn't check.

The design is the agent's, and the owner agreed to it.

## Options rejected

- **A check in the gate:** no real run made such a tag. Only a person can make one, as the way round a broken workflow. [ADR 0019](0019-guard-against-mistakes-not-attacks.md) guards against the mistakes of a builder, and a builder locks through the workflow.

## Consequences

- An owner who makes a lock tag by hand must check that its commit only adds tests.

## Status

Accepted.
