# 0068. The owner picks the notes

## Context

ADR 0066 stopped agents from filing queue issues during a run, and put each problem that they notice in the milestone PR's `## Notes` section. A milestone can still collect many notes, and many of them name the same fault. The owner wants one short pass for each milestone, where dropping a note is the default, so that the work ends.

## Decision

- At each write of the milestone PR's body, `run-milestone` collects the notes of the milestone's PRs and verdicts. It merges two notes that name the same fault in the same file.
- Each note gets a pick. It is `fix now` when it names a criterion or a spec line that the milestone's work breaks. It is `queue` when it names a real failure that showed the fault. Each other note is `drop`.
- The section keeps at most 10 notes, `fix now` first, and says how many the cap left out. Each note says what ignoring it would cost.
- The owner keeps notes by their numbers, in one comment that starts with `factory-notes: keep`. Only those become queue issues, and `run-milestone` files them once. A note that the owner doesn't keep is gone, and no note carries into the next milestone.
- A problem that blocks the work stays an escalation, so it reaches the owner at once.

The owner chose this on 2026-12-21: "Write it in".

## Options rejected

- **List every note.** A long list is work for the owner, and it is how the queue grew.
- **Keep a note that the owner doesn't pick for later.** It would come back each milestone.

## Consequences

- The owner reads at most 10 notes for each milestone, and answers once.
- A real fault that the owner drops is lost until it shows again.

## Status

Accepted.
