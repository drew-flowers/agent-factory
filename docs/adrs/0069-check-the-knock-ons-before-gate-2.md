# 0069. Check the knock-ons before gate 2

## Context

At the review of milestone 16, the owner chose to fix six notes before the merge. Five of them were knock-ons: a line of a spec or a skill that states a rule, a step or a list that an issue of the milestone changed, and that no criterion of that issue named. For example, #546 added the line `factory-criterion-narrowed:` to the fail list of `verify-pr`, but no criterion named a step that reads the line, or the start of `work-issue`, which reads the owner's decision. The verifier found each knock-on, but only as a note, after the build. Each note became an issue of a later round.

The owner said that they would be disappointed if the work to do kept piling up with every milestone.

## Decision

- `check-criteria` has a kind of probe, **Knock-ons**. For each draft issue, it lists each line of the specs and the skills on the build branch that states a rule, a step or a list that the issue changes. Each such line that no criterion and no out-of-scope line of the changeset names is a finding.
- `/shape` gives each finding a fix at gate 2: a criterion of the issue, or a change to the docs at step 6.
- In `verify-pr`, which runs the same kinds of probe, a finding of this kind is a note for the owner, as ADR 0065 says of each finding that no fixed check gives.
- This widens what ADR 0045 lets `check-criteria` read: the probe also searches the specs and the skills that the draft doesn't name. It also adds a fix to the fixes that ADR 0045 lists for a finding.

The agent proposed the probe after the owner's answer at gate 1, and the owner chose to build it in milestone 16.

## Options rejected

- **Fix the six notes only.** The next milestone's knock-ons would again arrive as notes after the build.
- **A queue issue for a later milestone.** The owner chose to build it now.
- **Fail a PR for a knock-on.** ADR 0065 lets only fixed checks fail a PR, and a reading of the knock-ons is no fixed check.

## Consequences

- A knock-on reaches the owner at gate 2, as a criterion or a change to the docs, and not as a note after the milestone.
- Each run of `check-criteria` reads more of the specs and the skills.
- The probe finds no fault in a criterion's own words, such as the words of #546 that made note 1.

## Status

Accepted.
