# 0059. An example covers only the state that it names

## Context

`/shape` writes an example criterion as one case: "Given <state>, when <action>, then <result>". `check-criteria` and `verify-pr` read each input that the criterion doesn't name as any value. So an example becomes a claim about every value of the inputs that it leaves out.

In milestone 11 of a project that uses the factory, #232's criterion 1 named a layer of water at 100°F and no air temperature. The locked test used air at 70°F. Under the owner's decision on #232, the criterion is false in cold air. The verifier failed the PR with the cause `criterion`, and the owner got a second escalation on the same issue. The cause `criterion` also came up in milestones 14 and 15 of this repo (#505, #539).

## Decision

- An example criterion starts with `Example:`. It names each input that its result depends on. For a simulation, that is each thing that touches what the criterion measures, such as the air around a puddle.
- An example covers only the state that it names. Each input that it doesn't name takes the value of the scene that the criterion gives. A claim for a class of states is a property criterion.
- `check-criteria` reports an example that leaves out an input that its result depends on, with the input.
- `verify-pr` judges an example in its named state only. A probe that changes an input that the example doesn't name gives a note for the queue, not a fail.

The owner agreed to this on 2026-12-20.

## Options rejected

- **Keep reading an unnamed input as any value.** That is what turned #232's example into a claim about all air.
- **Ban example criteria.** A property needs a class and a generator. Many behaviours have one case that matters.

## Consequences

- A criterion that the owner approves says what it covers, so a builder and the verifier read it the same way.
- `/shape` writes longer examples.
- A fault outside the named state goes to the queue, and a later milestone can make it a property.
- Principle `criteria-fit-the-purpose` still holds: when the purpose names a class, `/shape` drafts a property for it, or an example for each case. It no longer reads one example as the class.

## Status

Accepted. After this file merges, only this section changes, such as "Superseded by NNNN".
