# 0056. Check the rules for tests before the lock

## Context

In milestone 14, fail verdicts gave the cause `test` in #469, #471 and #488. Each was a locked test that broke this repo's rules for tests in `REVIEW.md`. It was a probe of an input that no real run gives, or a duplicate of another locked test. The verifier applies those rules, but only after the lock. So each fault cost a failed round, an amendment of the lock, and a decision of the owner (#470, #488). Queue issue #504 records the gap.

## Decision

Before the builder runs `lock-tests.sh`, it checks each new test against the project's rules for tests in `REVIEW.md`, and fixes each test that breaks one. For a duplicate, it searches the locked tests in `ACCEPTANCE_DIR`. A project with no rules for tests has nothing to check.

The owner agreed to make this rule from two decisions of one kind, as ADR 0044 says.

## Options rejected

- **A script that finds duplicates and probes.** Whether a test checks what another test checks, or gives an input that no real run gives, is a judgement. No script makes it reliably.
- **Leave it to the verifier.** The fault then costs a round, an amendment and the owner's decision.

## Consequences

- The builder reads `REVIEW.md` before the lock, not only before the PR.
- The verifier still judges each new test by the same rules.

## Status

Accepted.
