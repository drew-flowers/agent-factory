# Lab

What every topic shares. `/lab` keeps this current; `/shape` reads it.

## Intent

> What the product is and how much depth it wants, in the owner's words.

## Systems

| system | state | status | topic |
|---|---|---|---|
| <water> | <volume per cell> | <adopted / deferred / stubbed / parked> | <fire-and-water> |

## Interaction matrix

Row acts on column. Each cell holds a short rule and its fidelity (scripted, rule-based, simulated), `—` for none by decision, or `?` for not yet explored.

| | <water> | <fire> |
|---|---|---|
| **<water>** | — | <douses when volume ≥ threshold (simulated)> |
| **<fire>** | ? | — |

## Feedback loops

- **<Fire spread>** (reinforcing, confirmed by <fire-and-water> E2): fire heats neighbours → neighbours ignite → more fire.
- **<Fuel burnout>** (balancing, ?): fire consumes fuel → less fuel → fire dies.

## Topics

| topic | status |
|---|---|
| [<fire-and-water>](topics/<fire-and-water>.md) | <open / parked / ready / handed off> |
