---
name: guard-against-mistakes-not-attacks
description: "Principle: a gate, a lock or a check guards against mistakes made in good faith, not against someone who sets out to beat it. Use when designing or changing a gate, a lock, a check or a guard."
---

# guard-against-mistakes-not-attacks

## When

Designing or changing a gate, a lock, a check or a guard.

## Rule

Build each guard that a criterion requires. For each other guard, guard against the mistakes that an agent or a person makes in good faith, and don't guard against someone who sets out to beat the guard. So leave a hole open when only a deliberate attack uses it, and closing it adds a step, a file or a refusal to each correct run.

## Why

The people and the agents who use the factory want it to work. A guard against a deliberate attack adds steps, files and refusals to every correct run, and someone who sets out to beat a guard finds another way round it. A guard against a mistake catches the faults that really happen.

## Who uses it

The builder (`work-issue`) and `/shape`.

## How to cite it

Cite it by its name, `guard-against-mistakes-not-attacks`, as the section "Principles" of `work-issue` says.
