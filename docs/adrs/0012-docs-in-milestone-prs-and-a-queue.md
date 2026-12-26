# 0012. Keep specs and decisions in the milestone PR, and ideas in a queue

## Context

`SPEC.md` held the product's design in one file, and `/shape` pushed it to the trunk. It grew long, one file wouldn't suit a large repo that already exists, and the intent was quotes, which don't distill what the owner meant. Problems noticed during builds went into a `## For /shape` section of each milestone PR.

## Decision

The docs are specs in `docs/specs`, ADRs in `docs/adrs`, an index in `docs/README.md` and the roadmap in `docs/roadmap.md`, with folders set in `.factory/config`. `/shape` commits them to the milestone branch, and the owner reviews them with the code. A spec's Intent quotes nobody. Ideas, roadmap changes and noticed problems are issues labelled `factory:needs-refinement`, which also hold designs in progress. No session asks the owner about the roadmap unless the owner is setting goals.

## Options rejected

- **The roadmap in GitHub milestones:** the owner chose a file that changes through milestone PRs.
- **Push the docs to the trunk:** the owner doesn't want anything pushed to the trunk.
- **A separate `factory:draft` label:** it meant almost the same as the queue.
- **A dashboard skill and a retrospective skill:** the factory already records problems as they come up.

## Consequences

- The trunk's roadmap is only as current as the last merged milestone. Ideas between milestones wait in the queue.
- Builders and verifiers read only the docs an issue names.
- Supersedes [0011](0011-design-draft-in-an-issue.md).

## Status

Accepted. Superseded in part by 0105: the factory looks back at the end of each milestone.
