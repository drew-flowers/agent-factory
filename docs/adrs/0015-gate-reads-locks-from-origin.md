# 0015. Read lock tags from origin only

## Context

The gate read lock tags from the clone it ran in. After `git tag acceptance/5.1 <head>`, with no push, the gate merged a PR whose builder changed a locked test to fit the code. Nothing on GitHub showed it. The lab found this as F1, and probe P7 shows it. See [the lab's findings](../lab/formal-methods/README.md).

## Decision

The gate fetches the lock tags from origin each time it runs, into refs of its own, and reads only those. The clone's own tags don't count. The owner approved the outcome in the roadmap. The mechanics are the agent's.

## Options rejected

- **Fetch tags with `--force` and `--prune-tags` into the clone's tags:** it changes the tags of the person who runs the gate. It also fails if something makes a tag between the fetch and the read.
- **Ask origin with `git ls-remote` for the names only:** the gate also needs each tag's commit and files.
- **Rely on the test-lock hook:** the hook gives early feedback only. See [ADR 0006](0006-test-lock-hook-gives-early-feedback.md).

## Consequences

- A tag that the owner makes by hand counts only after the owner pushes it.
- A lock that someone deletes from origin stops counting at the next run.
- The verifier still reads the clone's tags. A local tag can mislead it, but then its verdict names a lock that isn't the newest on origin, and the gate refuses. See [ADR 0016](0016-verdict-names-its-lock.md).

## Status

Accepted.
