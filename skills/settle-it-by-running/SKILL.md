---
name: settle-it-by-running
description: "Principle: answer a question that an experiment can answer by running a throwaway script or a prototype, and use the result. Use when a decision depends on how a tool behaves, which option is faster, or another fact that a run can show."
---

# settle-it-by-running

## When

A question that an experiment can answer, such as how a tool behaves or which option is faster.

## Rule

Write a throwaway script or a prototype, run it, and use the result. Don't ask the owner, and don't guess. `/shape` can also open a `/lab` topic with the owner for a larger experiment. Only questions of taste and intent go to the owner.

## Why

A guess about a fact is wrong as often as it is right, and a wrong guess costs a round of review. The owner knows the intent, not how a tool behaves on this machine. A run of a few minutes gives the answer that neither a guess nor the owner can give.

## Who uses it

The builder (`work-issue`) and `/shape`.

## How to cite it

When the result changed a choice, write a line of its own where the choice shows, such as the PR body:

`factory-principle: settle-it-by-running: <the choice it changed, and the option it rejected>`

The section "Principles" of `work-issue` holds the precedence of the principles and the rules for citations.
