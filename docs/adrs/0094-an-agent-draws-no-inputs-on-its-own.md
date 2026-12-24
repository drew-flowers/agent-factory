# 0094. An agent draws no inputs on its own

## Context

In projects that use the factory, the verifier chose very large runs of random inputs. The runs were of two categories:

- **Volume in place of the right state.** A locked test drew many random inputs. Its setup made the state that the criterion names impossible, and nothing in the test noticed. After the fix, the verifier drew far more inputs, most of them outside the criterion. They found nothing to fix.
- **Scale before use.** The verifier compared a refactor with its base by long random sessions of the whole product. They found one fault, which a scene of a few lines also shows. The issues that let a person use the product from start to finish were still open.

The factory's text invites this. It tells the verifier to probe each hostile member of a class. It tells it to compare the base and the head of a refactor on the same inputs. It never says what is enough.

The owner: "Both of these cases suggest a lack of perspective and mistake maximalism for for thoroughness."

## Decision

- An agent names the mistake that each test would catch, and picks the smallest scene that would show it.
- A builder and a verifier draw no inputs on their own, whatever reason they have. Only a criterion that the owner approved, or an experiment of `/lab` that the owner agreed, asks for them.
- Each rule of a domain model gives the scene that would show it broken. The owner corrects the scene with the rule.
- A person can use a slice before any run at scale.

The owner chose targeted scenes over a random run on each PR, and accepted that a rare fault can be missed. The agent then proposed that an agent could make a large run when it states a reason. The owner refused that: "Honestly surprised that that was seen as a feasible option in the first place". The agent designed the rest.

## Options rejected

- **A stated reason allows a large run.** An agent can always write a reason, so the rule would stop nothing.
- **A fixed limit on the number of cases.** The number has no derivation. A small run can be as thoughtless as a large one.
- **One modest random run on each PR.** It keeps the habit that causes the fault.
- **Fail a PR for too much testing.** A fail costs a round, and the code can be right (ADR 0065).

## Consequences

- Some faults that random play would find reach the owner, who files them with `/bug`.
- Gate 1 has one more thing to correct for each rule: its scene.
- No script enforces the ban. The owner sees a breach in the verdict.
- A cleanup can wait behind the issues that make a slice usable.

## Status

Accepted.
