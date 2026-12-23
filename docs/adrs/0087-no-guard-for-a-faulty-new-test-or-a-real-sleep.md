# 0087. Add no guard for a faulty new test or a real sleep

## Context

Two queue issues asked for a guard on new tests before the lock.

- **#537:** a new test may fail before the code exists. So the lock accepts a test that fails for a fault of its own. In milestones 15 to 18, five locks held such a test. The builder found each one itself, 5 to 14 minutes after the lock and before any verdict. Each fix took one amendment.
- **#622:** the ban on real sleeps reads the text of a test. The tests of #611 slept inside the product, from a setting, so the ban didn't see them. The verifier found them, in a verdict that also had two faults in the code.

## Decision

The factory adds no guard for either fault. The owner: "close both with no change".

## Options rejected

- **Show why each new test fails:** four of the faulty locks ran again at their own commits. Each test stopped first at the missing behaviour, so its output didn't show the fault.
- **A draft of the code before the lock:** it would show the faults. It adds work to each issue with a lock, and the tests would no longer come before any code.
- **A record of each sleep during the check:** the fault came up once. Older locked tests also start sleeps of a second or more.

## Consequences

- A builder sometimes spends an amendment on a faulty test.
- The verifier stays the guard against real sleeps that the ban can't see.

## Status

Accepted.
