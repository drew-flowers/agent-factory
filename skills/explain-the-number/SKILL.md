---
name: explain-the-number
description: "Principle: before you act on a measurement, state how many runs it comes from and how much it varies. Use when acting on a number, such as a budget criterion, a count or a result from a harness."
---

# explain-the-number

## When

Acting on a measurement, such as a budget criterion, a count or a result from a harness.

## Rule

Before you act on a number, state how many runs it comes from and how much it varies between runs. State how large a difference noise alone makes. Report the median with the spread. Treat a difference that is smaller than the noise as no difference.

## Why

One run of a measurement can differ from the next by more than the change that it is said to show. A decision from that run follows the noise, and the next run reverses it.

## Who uses it

The builder (`work-issue`) and `/shape`.

## How to cite it

When it changed a choice, write a line of its own where the choice shows, such as the PR body:

`factory-principle: explain-the-number: <the choice it changed, and the option it rejected>`

The section "Principles" of `work-issue` holds the precedence of the principles and the rules for citations.
