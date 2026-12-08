---
name: model-the-domain
description: "Principle: give each concept of the domain one place in the code, and build the class of input that a criterion names, not one branch for each example. Use when implementing the code that an issue's criteria require."
---

# model-the-domain

## When

Implementing the code that the criteria require.

## Rule

Give each concept of the domain one place in the code. If a new case adds a branch to a chain of special cases, model the concept that the chain stands for. Implement the class of input that the issue names, not one branch for each example.

## Why

The criteria give examples, but the owner asked for the class. A branch for each example misses the members that no example names. One model of the concept covers them, and a later change extends one rule more easily than a list of cases.

## Who uses it

The builder (`work-issue`).

## How to cite it

Cite it by its name, `model-the-domain`, as the section "Principles" of `work-issue` says.
