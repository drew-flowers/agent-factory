# 0066. Agents file no queue issues during a run

## Context

An agent filed each problem that it noticed as a queue issue, without asking the owner. The queue got 166 issues in two weeks, 67 of them around milestone 14. 33 of the 37 open queue issues were filed by agents. The owner said: "All this work, all this verification, but it's like the work is never done."

## Decision

- During a run, the builder, the verifier and `run-milestone` file no queue issue. A problem that one of them notices is a note. A note is a `factory-note:` line in the PR body, a note in the verdict, or a line of the milestone PR's `## Notes` section.
- The milestone PR's `## Notes` section lists each note of the milestone's issues. The owner decides at the review which notes become queue issues.
- `run-milestone` runs `counts.sh` without `--file`, so the counts file no queue issue.
- `/shape` and `/bug` still create queue issues for what the owner asks for.

The owner chose this on 2026-12-21, with the rethink of the gates.

## Options rejected

- **A cap on queue issues for each milestone.** It still files work that the owner never chose.

## Consequences

- The queue holds only what the owner chose.
- A note that the owner doesn't take is lost after the milestone review, by design.

## Status

Accepted.
