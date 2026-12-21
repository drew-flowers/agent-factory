# 0060. Run each example before the owner approves it

## Context

In milestone 11 of a project that uses the factory, the owner approved criteria whose numbers no run had checked:

- #231: "kindling at 400°F burns". It doesn't. At 500°F it does. The property also passed on the base already.
- #240: "a kindling placed at 350°F burns none". It burns 0.8% of its fuel at 10 ticks a second. "4.6e-12 of the energy booked" had three readings, and the worst scene measured 6.3e-12.

A builder found each of these after the issue started, and each became an escalation. The code that the criteria ran on was on the build branch when the owner approved them.

## Decision

- `check-criteria` gets a new kind of probe, "Run the example". For each example and budget criterion whose code is on the build branch, it builds the criterion's scene in a throwaway program and runs it.
- It reports a finding when the result already holds on the build branch, can't hold, or holds only for some values of a number that the criterion gives. The finding gives the measured value.
- `/shape` shows the measured value next to each number of the changeset. The owner settles each finding at gate 2.
- `verify-pr` runs the same probe, as it runs each kind of probe of `check-criteria`.

The owner agreed to this on 2026-12-20.

## Options rejected

- **Ask the owner for each number.** The owner can't judge 400°F against 500°F without a run.
- **Leave the numbers to the builder.** Then a builder changes what the owner approved.

## Consequences

- A wrong number reaches the owner at gate 2, when it costs a word, not an escalation.
- `check-criteria` takes longer, and needs the project's build to run.
- A criterion whose code isn't on the build branch yet still has no run. Its number stays a question for the owner, as ADR 0049 says for a budget.

## Status

Accepted. After this file merges, only this section changes, such as "Superseded by NNNN".
