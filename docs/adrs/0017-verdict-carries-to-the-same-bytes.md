# 0017. Carry a verdict over only to the same bytes

## Context

A verdict counts for a later head with the same patch, so that a rebase needs no new verdict. The gate compared patches with `git patch-id --stable`, which ignores white space. So a change of white space only, after a pass, kept the verdict. In a language where indentation has meaning, such a change makes the code do something else. The lab found this as F3, and probe P1 shows it.

## Decision

The gate compares patches with white space kept, with `git patch-id --verbatim`. A verdict carries over only when the patch is the same byte for byte. The owner approved the outcome in the roadmap. The mechanics are the agent's.

## Options rejected

- **Drop the carry-over:** each rebase would need a new verdict, and a milestone branch moves at each merge.
- **A comparison of the gate's own, from `git diff` output:** more code to get wrong than the tool built for the job.

## Consequences

- The gate needs git 2.39 or later, which is from December 2022. With an older git, no verdict carries over, and the gate asks for a new verdict.
- A change of line endings after a pass needs a new verdict.

## Status

Superseded by 0020.
