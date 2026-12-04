# 0013. Let scheduled jobs only observe and propose

## Context

The owner wants jobs on a cadence, such as housekeeping every N issues. A job that runs without the owner must not change what the owner approved.

## Decision

A scheduled job observes, measures and proposes. It reports only through a door that exists: a bug filed with `/bug`, a queue issue, or a notification. Each job stays within a time and cost limit.

## Options rejected

- **Jobs that fix what they find:** they would change approved work without a gate.

## Consequences

- Every fix still goes through `/shape` or `/bug`, and then the gate.

## Status

Accepted.
