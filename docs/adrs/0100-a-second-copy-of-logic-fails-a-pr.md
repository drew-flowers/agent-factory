# 0100. A second copy of logic fails a PR

## Context

ADR 0065 makes each judgement of the verifier a note, because a failed round costs about $3.50 to $5. In a game project, 9 of the 23 findings of a design review quoted `model-the-domain`. Most of them were one fact that several places in the code worked out. The review also missed copies. A later change is less likely to reach each copy, and later agents take the copies as normal.

## Decision

- A verdict is also `fail` when the PR adds a second copy of logic. The source has the first copy already, or the PR adds both. This adds one case to the list of ADR 0065. Each other judgement about design stays a note.
- The finding names both places, and a change of a rule that would have to reach both. With no such change, it is no finding.
- The builder knows the consequence before it writes code, searches the source first, and names in the PR body what it reused.
- A builder that disagrees says so in a note. When the next verifier still finds the copy, the finding goes to the fix round of the milestone (ADR 0101), and fails the PR no more.
- The verdict gives the cause `copy`, so the counts show what this rule costs.

The owner decided on 2026-12-26 that such a PR fails, and that the builder knows it first. The cause and the way to disagree are the agent's.

## Options rejected

- **A note, as for each other judgement.** The copies then reach the design review, which misses some of them.
- **A script that finds copies.** In the game project, a detector of equal tokens found 1 of the 9 findings.
- **A fail for each code standard.** The owner chose to judge a milestone by the faults that stay, and not by each fault that a PR adds.
- **Escalate a dispute to the owner.** The owner wants this work to be largely invisible.

## Consequences

- Some PRs need one more round.
- A verifier can call two places a copy when they answer different questions. That costs one more round at most.

## Status

Accepted.
