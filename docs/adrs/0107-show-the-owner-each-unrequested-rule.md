# 0107. Show the owner each rule that nobody asked for

## Context

Ten PRs that merged between 2026-12-15 and 2026-12-27 added a rule to text that agents load. No criterion of their issues named the rule. The milestone PR lists at most 10 notes, and picks `drop` for each note that names no broken criterion and no real failure. In the milestone PRs that the search covered, one of the ten rules is in the notes as a rule that no criterion names. The others reached the trunk, and the owner never saw that nobody asked for them.

## Decision

- The verifier reports each unrequested rule in a line of its own. The report changes no verdict.
- The gate carries each line to the owner. The milestone PR lists each one in its own section, with no cap.
- The owner's merge accepts each rule that the milestone PR shows. The owner names each rule to remove, and `run-milestone` undoes it.
- Into the trunk, an unrequested rule makes the PR wait for the owner.

The owner chose that a rule stays when they merge without a word. The form of the report and of the list is the agent's.

## Options rejected

- **Fail the PR:** a rule that no criterion names can be a good one, and a judgement of a model fails no PR ([ADR 0065](0065-only-fixed-checks-fail-a-pr.md)).
- **Remove each rule that the owner doesn't keep:** each good rule would need an answer from the owner.
- **Keep it a note, with a higher cap:** the pick of a note asks what the note costs to ignore. An unrequested rule has no known cost, so it stays at the end of the list.
- **Ask the builder to show that the rule prevents a real fault:** no case is known in which one of the ten rules did harm.
- **Also list product behaviour that nobody asked for:** the verdicts on PRs with locked tests show no such case.

## Consequences

- The milestone PR gets one more section.
- The verifier can miss a rule. The section says so.

## Status

Accepted.
