# 0101. The owner decides on each design finding

## Context

ADR 0075 fixes at most 10 findings of a design review, and the milestone PR lists the rest. Nothing records what the owner chose for them. In a game project, 7 of the 23 findings of a later review repeated 6 findings of the first review. In this repo, 2 of the 6 findings of milestone 21's review repeated a finding that an earlier milestone PR listed.

## Decision

- Each design finding ends as fixed, queued or left on purpose. Silence is no decision.
- The file `design-findings.md` in `DOCS_DIR` records each finding that isn't fixed, with its state.
- The milestone PR asks once, and the owner answers with `factory-design: fix`, `queue` or `leave`, and the numbers of the findings. The PR waits for no answer.
- A finding that the owner left on purpose comes back once when it grew, with only what is new.
- When the owner closes the queue issue of a finding, and the fault is still there, the owner is asked once more.
- The review still reads the code with no history. It reads the record only after it writes its findings.

The owner chose the measure, the return of a finding that grew, and what a closed queue issue means. The record, its place and the form of the answer are the agent's. A model check of the paths found four gaps in the first design, and the spec holds the fix of each one.

## Options rejected

- **Read old milestone PRs in place of a record.** An answer in an old PR is hard to find, and each reader must read every PR.
- **A queue issue for each finding.** Agents file no queue issue during a run (ADR 0066).
- **Count a merge with no answer as `leave`.** Then a fault that nobody decided on is never asked about again.
- **Let the review read the record first.** The review then looks for what the record holds, and its value is that it has no history.

## Consequences

- The milestone PR has one more question for the owner, with at most 10 findings.
- A project with a design review gets one more file in its docs.

## Status

Accepted.
