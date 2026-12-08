---
name: downstream-from-intent
description: "Principle: choose the option that serves the purpose of the work and that later agent sessions can build on, not the option that only meets the letter of a criterion. Use when the criteria and the docs leave a decision open, and no narrower principle settles it."
---

# downstream-from-intent

## When

A decision that the criteria and the docs leave open.

## Rule

Look downstream from the intent of the work. Bring in good practice. Choose the option that serves the purpose of the work, not the option that only meets the letter of a criterion. When two options both serve it, choose the design that the next session can read and extend.

## Why

A criterion records part of what the owner wants. An option that meets its letter and misses its purpose passes every check, and the owner then gets a product that they didn't picture. Later sessions build on this work with no memory of it, so a design that they can read costs less each time.

## Who uses it

The builder (`work-issue`) and `/shape`.

## How to cite it

Cite it only when no narrower principle changed the choice. Write a line of its own where the choice shows, such as the PR body:

`factory-principle: downstream-from-intent: <the choice it changed, and the option it rejected>`

The section "Principles" of `work-issue` holds the precedence of the principles and the rules for citations.
