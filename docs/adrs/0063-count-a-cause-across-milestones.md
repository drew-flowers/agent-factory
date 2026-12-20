# 0063. Count a cause across milestones

## Context

`counts.sh` files a queue issue when two issues of one milestone share a cause other than `code` (ADR 0026). It counts one milestone at a time. The cause `criterion` came up in milestones 14 and 15 of this repo (#505, #539), and in milestones 6 and 11 of a project that uses the factory. Each queue issue showed one milestone, so no queue issue showed the pattern.

## Decision

- `counts.sh` also counts each cause other than `code` and `other` over the last 3 milestones, as the count for one milestone skips both,, the current one included.
- When a cause comes up in 2 of those milestones or more, the queue issue for the cause lists each milestone with its findings. A second run files no second issue for the same cause and the same 3 milestones.
- 3 milestones is a parameter. Its derivation: the cause `criterion` came back within 2 milestones here, so 3 milestones see it twice.

The owner agreed to this on 2026-12-20.

## Options rejected

- **Count every milestone.** An old cause that a later milestone fixed would keep coming back.
- **Leave it to `/shape`.** `/shape` reads the queue issues one at a time, and each shows one milestone.

## Consequences

- A cause that comes back reaches `/shape` with its history.
- `counts.sh` reads the verdicts of 3 milestones, so it makes more calls to GitHub.

## Status

Accepted. After this file merges, only this section changes, such as "Superseded by NNNN".
