---
name: from-first-principles
description: "Principle: a change to a spec, a skill, a doc or code changes each place that its idea touches, so that the result reads as one design, as if the idea had been there from the start. The history goes in the ADRs, the issues and the commits. Use when changing a spec, a skill, a doc or code, and when the verifier reads a diff."
---

# from-first-principles

## When

A change to a spec, a skill, a doc or code. Reading the diff of such a change to judge it.

## Rule

Find each place that the change's idea touches, and change it there. Then the result reads as one design, as if the idea had been there from the start:

- When a new rule changes how an earlier step works, rewrite that step so that it does what the rule says. Don't add the rule as a new line at the end of the section and leave the step as it was.
- When the change alters a behaviour that a spec, a skill or a doc states, change the line that states it. Don't add a second line that contradicts it.
- The history goes in the ADRs, the issues, the commit messages and the PR body: what the idea replaced, and the fault or the issue that led to it. A line in a skill, a spec, a doc or the code says what is true now. It names no fault that a change fixed, and no issue.

A diff breaks this rule when it adds a line that changes an earlier step or line and leaves that step or line as it was, or when it adds a line that names a fault that the change fixed or its issue.

## Why

An agent reads a skill or a spec with no memory of how it grew. A rule at the end of a section that contradicts a step above it gives that reader two instructions, and a lazy reader follows the first. History in the text makes the reader work out which line is still true. One design is shorter, and the next change finds each rule in one place.

## Who uses it

The builder (`work-issue`), `/shape` and the verifier (`verify-pr`). The verifier records a finding where the PR's diff breaks the rule, as its step 7 says.

## How to cite it

Cite it by its name, `from-first-principles`, as the section "Principles" of `work-issue` says.
