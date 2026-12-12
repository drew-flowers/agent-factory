---
name: criteria-fit-the-purpose
description: "Principle: a criterion covers the class of cases that its purpose names, and an example is one case of the class. Use when drafting criteria, when the owner gives an example, and when a goal or a criterion uses a word that names a class, such as \"purpose\", \"input\" or \"error\"."
---

# criteria-fit-the-purpose

## When

Drafting the criteria of an issue. The owner gives an example of what they want, of a fault or of a case. A goal or a criterion uses a word that names a class of things, such as "purpose", "input", "error" or "user".

## Rule

A criterion covers the class of cases that its purpose names. An example is one case of the class:

- **Name the class.** For each example, find the purpose that the example serves. Then find each case that the same purpose covers, in the docs, the code, the closed issues and the owner's words. The criteria name that class. Each case of the class is in a criterion or in an out-of-scope line.
- **Cover more than the example.** At least one criterion is about a case of the class other than the example. A criterion that names only the example's case covers one case, not the class.
- **Define the class words.** For each word in the goal or in a criterion that names a class, the issue states what the word covers: it lists the cases of the class, or it names the line of a doc that lists them.

An example from the owner is a case that the criteria cover. It isn't the limit of the criteria. The class of cases is a question about intent, so the owner answers it when the docs, the code, the closed issues and the owner's words don't list its cases.

## Why

A builder turns each criterion into a test, and builds what the tests ask for. A criterion that copies one example makes the builder build for that example. Then each other case of the purpose breaks, and every check passes. A word that the issue doesn't define lets the builder read it as the example. A class that the issue lists gives the builder and the verifier the same cases.

## Who uses it

`/shape`, when it draws out the intent and drafts the criteria.

## How to cite it

Cite it by its name, `criteria-fit-the-purpose`, as the section "Principles" of `work-issue` says.
