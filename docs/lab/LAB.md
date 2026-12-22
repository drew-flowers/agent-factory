# Lab

What every topic shares. `/lab` keeps this current; `/shape` reads it.

## Intent

> The factory turns what the owner approved into merged, proven work. [...] The third is how much of the owner's Claude plan each merged issue uses. It goes down only where the owner steps in no more often.

From the Core of [the factory's spec](../specs/factory.md).

## Systems

| system | state | status | topic |
|---|---|---|---|
| verifier | verdict, findings, model | adopted | [cheaper-models](topics/cheaper-models.md) |
| lander transport | CI state, `land.sh` result, model | adopted | [cheaper-models](topics/cheaper-models.md) |
| builder | locked tests, code, model | adopted | [cheaper-models](topics/cheaper-models.md) |

## Interaction matrix

Row acts on column. Each cell holds a short rule and its fidelity (scripted, rule-based, simulated), `—` for none by decision, or `?` for not yet explored.

| | verifier | lander transport | builder |
|---|---|---|---|
| **verifier** | — | ? | ? |
| **lander transport** | ? | — | ? |
| **builder** | ? | ? | — |

## Feedback loops

- **Failed round** (reinforcing, ?): weaker builder → more fail verdicts → more builders and verifiers → more usage. `builder-model.sh` balances it: after two fails, the builder uses the session's model.

## Topics

| topic | status |
|---|---|
| [cheaper-models](topics/cheaper-models.md) | open |

Two older topics have findings but no journal: [formal-methods](formal-methods/README.md) and [verify-skill-changes](verify-skill-changes/README.md).
