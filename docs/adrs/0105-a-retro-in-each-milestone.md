# 0105. Look back at the end of each milestone, and propose lessons

## Context

ADR 0026 put counts of causes in the place of a retrospective, because the owner didn't want a skill that someone must remember to run. The counts say how often a cause came up. They skip plain faults in the code, and they name no theme. So the same kind of problem came back in later milestones, and the owner asked what prevents that.

The first idea was a tally for each standard, and a warning with examples in each builder's brief. The owner rejected it: "I don't want one bug to keep getting quoted in every builder 6 months after it gets fixed."

## Decision

- `run-milestone` runs a retro by itself before each milestone PR (owner). It looks for themes in the issues and the escalations, and compares them with earlier milestones (owner).
- The retro proposes changes to ADRs, specs, `CLAUDE.md`, skills and checks (owner). At most three, and each needs two cases (agent).
- A lesson applies broadly, and holds no specific history (owner). A fresh agent that knows no history reads each one first (agent). The evidence is only in the PR body, which no builder loads (agent).
- The lessons go in a PR of their own. The owner's merge accepts them, and the milestone doesn't wait (owner agreed).
- When a theme comes back although it has a rule, the next proposal is no text of the same kind (agent, the owner agreed).
- The lessons PR goes into the milestone branch, and the next run saves a lesson that the merge order left behind (agent).

See [the retro](../specs/retro.md).

## Options rejected

- **A tally and warnings in each builder's brief:** old bugs would stay in the briefs for ever.
- **A skill that the owner runs:** ADR 0026 rejected it, and that reason still holds.
- **A file of lessons:** it only grows, and no agent reads it at the moment that it needs one.
- **The lessons in the milestone PR:** the owner couldn't reject a lesson without a change to the milestone.
- **The lessons PR into the trunk:** the numbers of its ADRs and the lines of the index would conflict with those of the milestone.
- **A script that finds themes:** it counts words. A shared cause needs judgement.

## Consequences

- Each milestone costs one more run of a fresh agent, and one more PR when there is a theme.
- The counts of ADR 0026 and ADR 0063 stay. The retro reads the same verdicts itself.

## Status

Accepted.
