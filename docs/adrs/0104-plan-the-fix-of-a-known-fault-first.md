# 0104. Plan the fix of a known design fault first

## Context

`/shape` never read the findings of an earlier design review. So it could plan new work on top of a known fault, and a builder takes the code that it finds as normal.

## Decision

- When a design changes code that has an open design finding, `/shape` puts a refactor for that finding first in the milestone.
- A finding that an open refactor already names gets no second one.
- The owner sees the refactor in the changeset, and can cut it.
- `/shape` plans no fix of a finding that the owner left on purpose, or of a finding on other code.

The owner chose this: "A".

## Options rejected

- **Only list the findings, and let the owner pick.** When the owner doesn't pick a finding, the new work builds on the fault.

## Consequences

- A milestone can hold a refactor that the request didn't name.

## Status

Accepted.
