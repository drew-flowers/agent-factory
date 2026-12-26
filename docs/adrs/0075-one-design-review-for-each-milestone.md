# 0075. Run one design review for each milestone

## Context

The review of a PR reads only its diff. In the game project of ADR 0072, one file grew from 220 to 751 lines over seven PRs, and no single PR was at fault. ADR 0065 made judgement findings into notes, because each one cost a round of $3.50 to $5.

## Decision

- `run-milestone` runs one design review of the whole source, after each issue of the milestone is closed.
- One round fixes at most 10 findings, in one refactor issue. The milestone PR lists the rest.
- Neither the review nor its round blocks the milestone PR. When the refactor issue needs the owner, `run-milestone` closes it unmerged, and lists its findings.
- The refactor issue goes to a builder with no `check-criteria` and no approval. It changes no behaviour, and the locked tests prove that.

The owner chose one review, one round and no block. The limits and the order of the findings are the agent's.

## Options rejected

- **A design review of each PR.** It costs a round for each judgement, and it doesn't see growth across PRs.
- **A second review inside a large milestone.** The structure that the owner agrees before the build is the main guard (ADR 0074). The owner is less concerned about a late find with that guard in place.
- **A review that blocks.** A judgement varies between runs, so it can't decide a merge.

## Consequences

- Each milestone that changes source costs one review, and at most one more issue.
- A fault that needs a larger refactor reaches the owner in the milestone PR.

## Status

Accepted. Superseded in part by 0101 and 0102. The round fixes each finding, and not only 10. The refactor leaves out a finding that it can't fix.
