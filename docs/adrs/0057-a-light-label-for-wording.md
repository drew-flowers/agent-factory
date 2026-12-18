# 0057. A light label for a change of wording

## Context

Every change to a skill's text got lazy-reading cases, an audit for each case of the skill, and a full verify. In milestone 14, 8 of the 15 issues changed only prose. Each got a `human` verdict, so the owner judged their audit findings anyway. A change of wording, a move of text or a fix of a typo changes no rule, but it paid the same cost as a new rule.

## Decision

- The label `factory:light` marks an issue that changes the words of a skill, and not what a reader of the text does. `/shape` proposes it at gate 2, and the owner approves it with the changeset. `issue.sh new --light` gives the issue both `factory:light` and `factory:no-lock`.
- Its criteria name each file and the change in it. It has no lazy-reading criterion.
- The builder writes no case, and runs `audit.sh --base` once on each changed file, with no case. The verifier runs the same audit once. It also reads the diff, and fails the PR when the diff makes a change that the criteria don't name.
- The verifier fails a light PR whose diff changes what a reader does, with the cause `criterion`.

The owner chose the label, approved at gate 2, over the two options below.

## Options rejected

- **The owner changes wording outside the factory, in a PR to the trunk.** That costs the owner a step for each change.
- **The full flow for all prose.** Wording changes keep their full cost.

## Consequences

- A light issue costs one audit call for each changed file, and a short verify.
- A rule that hides in a "wording" change gets no case. The owner's approval of the label at gate 2, and the verifier's check of the diff, guard against that.

## Status

Accepted.
