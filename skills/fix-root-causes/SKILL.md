---
name: fix-root-causes
description: "Principle: find the first wrong decision behind a fault, and fix it there, not where the symptom shows. Use when building a type:bug issue, or when fixing a finding of a fail verdict."
---

# fix-root-causes

## When

A `type:bug` issue, or a finding of a fail verdict.

## Rule

Find the first wrong decision that causes the fault, and fix it there, not where the symptom shows. If that decision is in a locked test, amend the test as the section "Wrong tests" of `work-issue` says. If it is in a criterion or the docs, which the builder doesn't change, escalate. If the same wrong decision causes faults outside the issue's criteria, file each one as a queue issue with the source `run`, and don't fix it in the PR.

## Why

A fix where the symptom shows leaves the cause in place. The cause then makes the same fault in another place, and a later session finds it with no memory of the first fix.

## Who uses it

The builder (`work-issue`).

## How to cite it

Cite it by its name, `fix-root-causes`, as the section "Principles" of `work-issue` says.
