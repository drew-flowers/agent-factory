# 0026. Count the causes of failed verdicts, in place of a retrospective

## Context

A fault that comes up in one issue often comes up again in the next, because nothing records its cause. The owner dropped a `/retro` skill: "My issue with it was that it shouldn't be an invocable skill, but a part of our process." The owner also doesn't want "to turn every small correction into hard rules".

## Decision

- A fail verdict carries one `factory-cause: <cause>` line for each finding. The causes are `criterion`, `test`, `check`, `code` and `tooling`.
- When `run-milestone` writes the milestone PR, a script counts each issue's fail verdicts, amendments, escalations and causes into a `## Counts` section.
- A cause other than `code` that two issues of the milestone share becomes one queue issue that quotes the findings. A second run files no second issue for the same cause and milestone.

The owner chose causes and counts as a part of the process. The list of causes and the script are the agent's.

## Options rejected

- **A `/retro` skill:** the owner wants the lessons from the process itself, not from a step that someone must remember to run.
- **A rule from each finding:** one finding alone is not a pattern, and the owner doesn't want every correction to become a rule.

## Consequences

- `/shape` sees a repeated cause as a queue issue, when the owner next sets goals.
- `code` is a plain fault, and no rule prevents it. The script counts it, but it makes no queue issue.

## Status

Accepted. Superseded in part by 0105: each milestone has a retro. The counts stay.
