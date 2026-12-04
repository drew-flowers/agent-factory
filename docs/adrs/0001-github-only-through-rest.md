# 0001. Call GitHub only through its REST API

## Context

Claude Code cloud sessions refuse GraphQL calls with a 403 error, and `gh pr` and `gh issue` use GraphQL. The owner runs the factory from cloud sessions.

## Decision

The factory calls GitHub only with `gh api` and REST paths. This came from #14, before milestone 1.

## Options rejected

- **`gh pr` and `gh issue`:** they fail in a cloud session.

## Consequences

- Every script and skill spells out its REST call.
- Some operations, such as resolving a review thread, need a REST path that the cloud proxy provides.

## Status

Accepted.
