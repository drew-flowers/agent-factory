# Lab

What every topic shares. `/lab` keeps this current; `/shape` reads it.

## Intent

> What the product is and how much depth it wants, in the owner's words.

## Systems

| system | state | status | topic |
|---|---|---|---|
| <retries> | <attempts per job> | <adopted / deferred / stubbed / parked> | <retry-storms> |

## Interaction matrix

Row acts on column. Each cell holds a short rule and its fidelity (scripted, rule-based, simulated), `—` for none by decision, or `?` for not yet explored.

| | <retries> | <queue> |
|---|---|---|
| **<retries>** | — | <re-enqueues failed jobs after backoff (simulated)> |
| **<queue>** | ? | — |

## Feedback loops

- **<Retry storm>** (reinforcing, confirmed by <retry-storms> E2): failures → retries → more load → more failures.
- **<Autoscaling>** (balancing, ?): deeper queue → more workers → shallower queue.

## Topics

| topic | status |
|---|---|
| [<retry-storms>](topics/<retry-storms>.md) | <open / parked / ready / handed off> |
