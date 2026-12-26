# 0065. Only fixed checks fail a PR

## Context

A fail verdict starts a fresh builder and a fresh lander, about $3.50 to $5 a round. In milestones 14 to 16, most fail findings were judgements. They were audit findings, places where a diff broke a principle, and tests that a verifier showed to be weak by breaking correct code. On one issue of a project that uses the factory, two rounds went to such tests, and the code was right for each finding.

## Decision

- A verdict is `fail` only when one of these holds:
  - The check fails.
  - A criterion isn't met, as a test or a run of the product shows.
  - A criterion has no test or run that proves it.
  - An amendment of the lock removes or weakens an assertion.
  - A property test doesn't seed its generator with a fixed value, or a budget test lacks its fixture.
- Each other finding of the verifier is a note for the owner, below the heading `Notes for the owner`. A note doesn't change the verdict. Such a note can be a place where the diff breaks a principle, or a fault of the rubric that no criterion covers. It can also be a weak test, when a run shows that the code meets its criterion.
- A `factory-choice:` line that breaks a condition makes the verdict `human`, so the milestone PR flags it.
- The verifier changes code on purpose to show that a test is weak only on a `risk:high` issue.
- An issue labelled `factory:no-lock` fails only when a change that a criterion names is missing from the diff.

The owner chose this on 2026-12-21: a weak test on correct code is "A note everywhere", and the gates of the rethink, "Make the PR".

## Options rejected

- **Keep judgement findings as fails.** Each one costs a round, and the owner reads the milestone PR anyway.
- **No verifier.** The verifier still catches a criterion that isn't met, such as several kinds of thing that shared one place, although the criterion refused it.

## Consequences

- A PR that meets its criteria merges in its first round more often.
- The milestone PR holds more notes for the owner.
- A weak test can stay locked until the owner makes a note of it into work.

## Status

Accepted. Superseded in part by 0096: the verifier runs no check on the PR's head, so a failed check gives no fail verdict. Superseded in part by 0100: a second copy of logic fails a PR.
