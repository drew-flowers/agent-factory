# 0101. Fix each design finding by default

## Context

ADR 0075 fixes at most 10 findings of a design review, and the milestone PR lists the rest. Nothing fixes the rest, and nothing records what the owner chose for them. In a game project, 7 of the 23 findings of a later review repeated 6 findings of the first review. In this repo, 2 of the 6 findings of milestone 21's review repeated a finding that an earlier milestone PR listed.

## Decision

- After the design review, `run-milestone` fixes each finding in one round, with no word from the owner. Each refactor issue holds at most 10 findings, and the round has as many issues as it needs.
- A finding whose fix changes a locked test gets a refactor whose PR waits for the owner's merge. The milestone PR doesn't wait for it.
- The file `design-findings.md` in `DOCS_DIR` records each finding that isn't fixed. The round of a later milestone tries an open finding again.
- The milestone PR asks nothing about the findings. The owner can leave a finding on purpose. It comes back only when it grew.
- The review still reads the code with no history. It reads the record only after it writes its findings.

The owner asked for this: "I'm hoping for this to be largely invisible to the factory user", and an "automatic fix round". The owner also chose the return of a finding that grew. The record, its place, the form of the answer and a round with no limit are the agent's. A model check of the paths shaped the rules for an answer that no session has read yet.

## Options rejected

- **Ask the owner about each finding: fix, queue or leave.** It was the first design. The owner must sort a list at each milestone, and the list can only grow.
- **Keep the limit of 10 findings for each milestone.** A review can give more than 10, so the rest waits, and new code builds on it.
- **Review again until no finding is left.** A judgement varies between runs, so the loop may never end.
- **Let the gate accept a changed locked test in a refactor.** The proof that nothing broke would then rest on a model's judgement (ADR 0076).

## Consequences

- A milestone costs about the same as before. The owner already read the findings and told an agent to fix or queue them, so the round only starts by itself. In this repo, a refactor of 10 findings cost $4.30 in milestone 19 and $6.91 in milestone 20.
- The owner merges at most one more PR for each milestone, and can skip it.
- A project with a design review gets one more file in its docs.

## Status

Accepted.
