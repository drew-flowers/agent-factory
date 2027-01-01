# Choosing tests

How an agent decides what to test, and when it has tested enough.

## Intent

### Core

An agent that understands a rule can say how the rule would break. It tests that, and stops. The quantity that matters: faults that a chosen scene should have caught and didn't. The second measure is runs of drawn inputs that the owner didn't approve, which must be none.

### Derived from the core

- The number of cases shows nothing about how well an agent understands the rule. A large run can miss the one state that matters.
- A scene that isn't what it claims to be proves nothing, however many times it runs.
- Only the owner decides that a question is worth a run of drawn inputs. An agent that could approve its own run would always find a reason.
- The factory can miss a rare fault that only a large run would find. The owner accepts that, and `/bug` fixes the fault when it shows.
- No locked test is dropped or weakened to save time (ADR 0042).

### What would feel wrong

- A very large random run, when none of its inputs holds the state that the rule is about.
- Long sessions that a program runs through the whole product, before a person can finish the first one.
- A reason that an agent writes for a large run that it already wanted.

## Behaviour

### Chosen scenes

- A chosen scene is a test or a run whose inputs an agent picked to show one mistake. It is the smallest scene that would show it.
- Each test, and each probe that runs the product, is a chosen scene, except the drawn inputs that a criterion asks for.
- The scene shows that it holds what it claims. For example, a test of an order with two discounts first asserts that the order has two discounts.
- Testing stops when each mistake that the agent can name has a scene.
- The principle skill `name-the-mistake` holds these rules. `/shape`, `/bug`, the builder and the verifier follow it.

### Drawn inputs

- Drawn inputs are inputs that a generator picks, such as random values or random sessions of the product.
- A builder and a verifier draw no inputs, except those that a criterion asks for. No reason of their own allows it. They test and probe with chosen scenes.
- A property criterion asks for them with a line `Drawn:`. The line gives the number of inputs, the seed and the states that they must reach. It also says why no chosen scene does the job. The owner sees the line at gate 2, and keeps it or cuts it. The test asserts that the drawn inputs reached each of those states.
- A property criterion is tested with a chosen scene for each edge and each state that it names, also when it has a `Drawn:` line.
- An experiment of `/lab` can draw inputs, because the owner agrees its card first.
- When a verifier suspects a fault that only drawn inputs would show, it doesn't run them. The verdict is `human`, as for each suspicion, and says what the verifier suspects.

### The verifier

- It runs a scene only for a criterion of the issue, a kind of probe of `check-criteria`, or an input that the rubric lists. For a refactor, it also runs one for each rule that the diff touches.
- After a fix, it tests the fix and what the fix could break. It takes the other results from the last verdict, for the parts that the new commits don't change.
- For a refactor, it plays chosen scenes on the base and on the head. They reach each rule that the diff touches.
- The verdict lists each scene with the mistake that it would show.
- A test of drawn inputs that no criterion asks for is a note for the owner.

### Use before scale

- `/shape` orders the issues of a milestone so that a person can use its slice from start to finish as early as possible.
- A question of the balance of the built product, such as an average or a share over many runs, waits until then. It goes to `/lab`, not to a locked test. A question whose answer decides the design still goes to `/lab` at once.

See [ADR 0094](../adrs/0094-an-agent-draws-no-inputs-on-its-own.md).

## Out of scope

- A script that finds or stops a run of drawn inputs. The verdict's list of scenes shows what the verifier ran.
- Budget criteria. Their fixture is one chosen scene, however large it is.
- Issues that have a lock, or a property criterion with a seed, from before this rule. Their tests stay as they are.
