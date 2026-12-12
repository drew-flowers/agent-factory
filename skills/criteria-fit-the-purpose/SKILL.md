---
name: criteria-fit-the-purpose
description: "Principle: a criterion covers the class of cases that its purpose names, and an example is one case of the class. Use when drafting criteria, when the owner gives an example, and when writing the goal of an issue."
---

# criteria-fit-the-purpose

## When

Drafting the criteria of an issue. The owner gives an example of what they want, of a fault or of a case. Writing the goal of an issue.

## Rule

A criterion covers the class of cases that its purpose names. An example is one case of the class: a case that the owner gives to show what a goal, a word or a criterion covers, such as one bug that a goal about bugs covers. Each statement of the owner's replies, an example included, also goes through `clarifications-keep-their-scope`.

- **Name the class.** For each criterion, find the purpose that it serves, and each case that the purpose covers. The owner's example is one of those cases. The criteria name that class, and each case of the class is in a criterion.
- **Define the goal's words.** The issue lists what each noun of its goal covers, such as each kind of "purpose" that a bug can break.

The class is part of the owner's intent, so the owner approves it. In the design and in the changeset, each case of the class names its source: the doc, the code, the closed issue or the owner's words that hold it. Mark each other case `(agent)`. The owner keeps or cuts each marked case before they approve.

## Why

A builder turns each criterion into a test, and builds what the tests ask for. A criterion that copies one example makes the builder build for that example. Then each other case of the purpose breaks, and every check passes. A word that the issue doesn't define lets the builder read it as the example. A class that the issue lists gives the builder and the verifier the same cases.

## Who uses it

`/shape`, when it draws out the intent and drafts the criteria.

## How to cite it

Cite it by its name, `criteria-fit-the-purpose`, as the section "Principles" of `work-issue` says.
