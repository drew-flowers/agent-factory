# 0030. Size issues by behaviour, and don't count the locked tests

## Context

`/shape` made each issue fit `MAX_LINES`, 400 changed lines. The count includes the locked tests, and tests were most of each PR. A typical issue PR changed 10 to 60 lines of product. `work-issue` also told the builder to "implement the smallest change that passes".

## Decision

- An issue is one change that a user or a caller could notice, with as many criteria as it needs.
- The gate doesn't count files in `ACCEPTANCE_DIR` towards `MAX_LINES`. `MAX_LINES` stays at 400.
- The builder implements what the criteria require, with the design that it would want to maintain.
- The list of hostile inputs leaves the generic skills. The builder and the verifier find the edges of a class from the criterion and the docs that it names. This repo's own list goes to its `REVIEW.md`.

The owner decided that milestones are ambitious and that issues are sized by behaviour. The setting and the wording are the agent's, and the owner can change them.

## Options rejected

- **A larger `MAX_LINES`:** the locked tests would still count, so a well-tested issue would still look large.
- **Count only product lines, with a new number:** no evidence yet says which number fits.

## Consequences

- The criteria, the lock and "stay inside the issue" still fix each issue's scope.
- One fresh verifier must still prove each issue. So a milestone grows more than an issue does.

## Status

Accepted. Its decision on `MAX_LINES` is superseded by [0041](0041-drop-max-lines-from-the-gate.md).
