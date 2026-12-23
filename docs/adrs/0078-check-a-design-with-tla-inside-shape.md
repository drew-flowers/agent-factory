# 0078. Check a design with TLA+ inside `/shape`, and leave out Lean

## Context

The lab topic [TLA+ and Lean on the factory](../lab/formal-methods/README.md) found eight faults in this repo's gate and skills. TLC, the checker for TLA+, found six of them. The roadmap then planned both tools.

On 2026-12-22, a trial modelled the spec of another project's engine in 74 lines of TLA+. All its runs took about 20 seconds. It showed:

- five faults that the project already knew,
- one new gap, which a probe confirmed on the real library,
- one false hit, which came from the model.

The agent knew the five faults before it wrote the model, so the trial isn't a blind test.

## Decision

- `/shape` offers a model check when a design adds a path, an actor or a promise (owner).
- It offers the check only in an area where several of them must hold together (agent).
- `/shape` runs the check inside the design conversation (owner: "Check inside shape"). `/lab` can also run one, as an experiment.
- Each hit is confirmed on real code, where code exists, before it becomes an issue (owner).
- Lean is out (owner).

## Options rejected

- **End `/shape`, and run the check in `/lab`:** each check would cost the owner a second conversation and a handoff.
- **Lean for decision logic:** the lab found that most of its theorems restate the function. A test of every combination shows the same.
- **A check of every design:** a small design has too few paths to need one.

## Consequences

- A design with a model check takes longer, because the agent writes a model.
- A model can be wrong. The agent sorts each hit before the owner reads it.

## Status

Accepted.
