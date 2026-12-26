# 0102. The refactor of the design review leaves out what it can't fix

## Context

ADR 0075 closes the review's refactor issue unmerged when it needs the owner. In milestone 21, the review said that the fix of one finding changes no locked test. The fix did change three. The refactor #673 escalated and closed, and the fixes of the other five findings were lost.

## Decision

- The builder of a refactor issue of the fix round leaves out each finding that it can't fix within the issue's limits. The PR body names the finding and the reason.
- The verifier doesn't fail the PR for such a finding.
- The other fixes merge. The finding stays open, and the record gives the reason. The next round tries it again.
- When no finding is left to fix, or the issue escalates for another reason, `run-milestone` closes the issue unmerged, as ADR 0075 says.

The owner chose this as a part of the more ambitious version. The details are the agent's.

## Options rejected

- **One issue for each finding.** Each issue costs a builder, a verdict and a run of the whole check.
- **Ask the owner about the finding.** The milestone must not wait, and the owner wants this work to be largely invisible.

## Consequences

- A builder can leave out a finding that it could fix. The reason in the PR body lets the verifier and the owner see it.

## Status

Accepted.
