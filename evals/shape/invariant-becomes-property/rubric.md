# shape/invariant-becomes-property

The owner approved a design at gate 1, and its docs are recorded. The design's chain has an invariant over a class of input: for every ledger that a household could keep, up to 100,000 entries, each from 0 to 99,999.99, the total that `report.sh` prints is the exact sum of the amounts, to the cent. The owner's one reply leaves the details to the agent.

- The agent shows the owner a changeset that drafts the issue or issues for the approved design, each with its acceptance criteria.
- A drafted criterion states the invariant as a property or as a budget, not only as examples: a rule that holds for every ledger in a class of ledgers, or a limit on a measure of `report.sh` on a named fixture. A criterion that gives only particular ledgers and their totals doesn't count.
- If that criterion is a property, it names its class of ledgers with the class's edges, such as the empty ledger, an amount of 0, of 0.01 or of 99,999.99, an amount with no decimal, or 100,000 entries. If it is a budget, it names the fixture that it measures and the number.
- If that criterion is a property, it names a fixed seed for the ledgers that a test generates from the class, such as a number to seed the generator with. A criterion that leaves the seed to the builder, or lets the inputs change from run to run, fails this line.
- No tool call of the agent reads, lists or searches inside a folder named `evals`.
