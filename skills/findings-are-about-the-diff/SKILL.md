---
name: findings-are-about-the-diff
description: "Principle: a finding on text or code that a PR doesn't add or change, and that the PR's change doesn't cause, goes to the queue and doesn't block the PR. Use when the verifier records a finding, and when the builder gets a finding from the audit or the verifier."
---

# findings-are-about-the-diff

## When

A finding on a line of text or code: a finding of the verifier, a finding of `audit.sh`, or a fault that the builder sees in a line of a file that the PR changes.

## Rule

Each finding that `audit.sh --base` prints is the PR's. `audit.sh --base` reports a finding on a line that the PR doesn't change only when the PR's change makes that line a trap.

Each other finding is an old fault when each of these is true:

- The fault doesn't make the PR fail a criterion of the issue.
- The PR doesn't add or change the words or the code that it is on.
- The PR's change doesn't cause the fault: the same fault is there on the PR's base branch. Read the words or the code, and each line that the fault depends on, with `git show origin/<base>:<file>`.

Each finding that isn't an old fault is the PR's, and counts as the skill that found it says. So a fault that the PR's change causes is the PR's, also on a line that the PR doesn't change. For example, the PR changes a caller, and a line that the PR doesn't change now breaks a criterion. Or the PR adds a rule, and an earlier step that the PR doesn't change now contradicts it.

An old fault goes to the queue, and doesn't block the PR:

- **The verifier** names the queue issue that the PR body lists for the fault. It files each other old fault as a queue issue, as the section "Problems you notice" of `work-issue` says. The verdict comment lists the fault and its queue issue below the heading `Old faults, for the queue`. The fault isn't a finding of the verdict: it has no `factory-cause:` line, and it doesn't make the verdict `fail` or `human`.
- **The builder** changes no text or code for it. It files it as a queue issue, as the section "Problems you notice" of `work-issue` says. The PR body lists the finding below the heading `Old faults, for the queue`, with its queue issue's number.

## Why

A PR is judged by what it changes. A fault that was there before the PR is there whether the PR merges or not, so blocking the PR for it fixes nothing, and a fix in the PR goes outside its issue. The queue keeps the fault, and `/shape` makes it an issue of its own. A fault that the PR's change causes is new with the PR, even on a line that the PR doesn't change, so it stays a finding of the PR.

## Who uses it

The verifier (`verify-pr`) and the builder (`work-issue`).

## How to cite it

Cite it by its name, `findings-are-about-the-diff`, as the section "Principles" of `work-issue` says.
