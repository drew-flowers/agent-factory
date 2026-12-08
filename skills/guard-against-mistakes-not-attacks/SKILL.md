---
name: guard-against-mistakes-not-attacks
description: "Principle: a gate, a lock or a check guards against mistakes made in good faith, not against someone who sets out to beat it. Use when designing or changing a gate, a lock, a check or a guard."
---

# guard-against-mistakes-not-attacks

## When

Designing or changing a gate, a lock, a check or a guard.

## Rule

Guard against the mistakes that an agent or a person makes in good faith. Don't guard against someone who sets out to beat the guard. Leave a hole open when closing it costs the right workflow more than the hole costs.

## Why

The people and the agents who use the factory want it to work. A guard against a deliberate attack adds steps, files and refusals to every correct run, and someone who sets out to beat a guard finds another way round it. A guard against a mistake catches the faults that really happen.

## Who uses it

The builder (`work-issue`) and `/shape`.

## How to cite it

When it changed a choice, write a line of its own where the choice shows, such as the PR body:

`factory-principle: guard-against-mistakes-not-attacks: <the choice it changed, and the option it rejected>`

The section "Principles" of `work-issue` holds the precedence of the principles and the rules for citations.
