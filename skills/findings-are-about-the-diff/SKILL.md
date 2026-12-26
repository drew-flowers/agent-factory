---
name: findings-are-about-the-diff
description: "Principle: a finding on text or code that a PR doesn't add or change, and that the PR's change doesn't cause, is a note for the owner and doesn't block the PR. Use when the verifier records a finding, and when the builder gets a finding from the verifier."
---

# findings-are-about-the-diff

## When

A finding on a line of text or code: a finding of the verifier, or a fault that the builder sees in a line of a file that the PR changes.

## Rule

A finding is an old fault when each of these is true:

- The fault doesn't make the PR fail a criterion of the issue.
- The PR doesn't add or change the words or the code that it is on.
- The PR's change doesn't cause the fault: the same fault is there on the PR's base branch. Read the words or the code, and each line that the fault depends on, with `git show origin/<base>:<file>`.

Each finding that isn't an old fault is the PR's, and counts as the skill that found it says. So a fault that the PR's change causes is the PR's, also on a line that the PR doesn't change. For example, the PR changes a caller, and a line that the PR doesn't change now breaks a criterion. Or the PR adds a rule, and an earlier step that the PR doesn't change now contradicts it.

An old fault doesn't block the PR, and is a note for the owner. A second copy of logic that the PR doesn't add is an old fault too, and it goes to the fix round of the milestone instead:

- **The verifier** lists the fault below the heading `Old faults` in the verdict comment. The fault isn't a finding of the verdict: it has no `factory-cause:` line, and it doesn't make the verdict `fail` or `human`. It lists a second copy that the PR doesn't add below the heading `Copies for the fix round`, and not below `Old faults`, as step 7 of `verify-pr` says.
- **The builder** changes no text or code for it. It writes it as a `factory-note:` line in the PR body, as the section "Problems you notice" of `work-issue` says. For a finding below the heading `Copies for the fix round`, it writes no `factory-note:` line, as step 6 of `work-issue` says.

## Why

A PR is judged by what it changes. A fault that was there before the PR is there whether the PR merges or not, so blocking the PR for it fixes nothing, and a fix in the PR goes outside its issue. The milestone PR lists the fault, and the owner decides whether it becomes an issue. A fault that the PR's change causes is new with the PR, even on a line that the PR doesn't change, so it stays a finding of the PR.

## Who uses it

The verifier (`verify-pr`) and the builder (`work-issue`).

## How to cite it

Cite it by its name, `findings-are-about-the-diff`, as the section "Principles" of `work-issue` says.
