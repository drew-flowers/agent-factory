# 0070. A wrong narrowing is a note, not a fail

## Context

ADR 0061 lets the builder narrow a criterion to the owner's decision, and says that the verifier fails the PR, with the cause `criterion`, when the narrowing breaks one of its conditions. ADR 0065 came later. It lists the only causes of a fail verdict, and a narrowing isn't one of them. At the review of milestone 16, `check-criteria` found that the two ADRs disagree.

A wrong narrowing makes the criterion's words wrong, not the code: the locked tests still check each state that they checked before. The counts of the milestone PR list each `factory-criterion-narrowed:` line, and the owner reads them at the milestone review.

## Decision

- `verify-pr` reads each `factory-criterion-narrowed:` line of the PR body, in step 5. A line that breaks a condition of ADR 0061 is a note for the owner, and the note names the condition. It doesn't fail the PR.
- This replaces the sentence of ADR 0061 on the verifier. The rest of ADR 0061 holds.

The owner chose this on 2026-12-21, at gate 2 of the fix-now notes of milestone 16.

## Options rejected

- **Keep the fail, and add it to the list of ADR 0065.** Each wrong narrowing would cost a build round for words that no test depends on, and the owner reads each narrowing at the milestone review anyway.

## Consequences

- A wrong narrowing reaches the owner as a note and in the counts, not as a fail verdict.
- ADR 0065's list of fail causes stays whole.

## Status

Accepted. After this file merges, only this section changes, such as "Superseded by NNNN".
