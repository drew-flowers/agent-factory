# 0027. Let tests that pin a skill's wording expire

## Context

Locked tests in `test/acceptance/` and `test/work-issue/` read the text of the skills. Some of them pin an interface, such as the verdict line or a label name. Others pin a sentence, such as a step of `shape` or `work-issue`. The gate refuses a PR that changes an acceptance test that it doesn't own, and the check runs every test. So an issue that changes a pinned sentence can't merge, and only the owner can fix the test.

Milestone 9 changes many pinned sentences.

## Decision

- A test that pins the wording of a skill expires: it doesn't stay locked for ever. The owner retires such tests by hand, in one PR into the trunk, before the milestone that changes the wording starts.
- A test that pins an interface stays locked. An interface is text that a tool reads, or a rule that other text depends on. Examples are a label name, a line prefix and a heading.
- An agent lists the tests and prepares the PR. The owner checks the list and merges it.

The owner chose this option.

## Options rejected

- **A mark that lets a later issue delete the test:** the verifier would then judge the deletion of a locked test. That is a new door round the lock.
- **Tests of wording in a folder that isn't locked:** the issue that changes the wording would also change its own tests. Nothing would check them.

## Consequences

- The PR that retires the tests goes round the gate, so the owner checks it alone.
- After the PR merges, no test checks the retired sentences. Milestone 10 makes tests of a skill's text prove its rule, not a phrase (#102).

## Status

Accepted.
