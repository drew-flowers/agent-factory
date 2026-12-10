# 0041. Drop MAX_LINES from the gate

## Context

The gate sent a PR to the owner, or flagged it in a milestone, when it changed more than `MAX_LINES` lines, 400 by default. `IGNORE_SIZE` named paths that didn't count. ADR 0030 kept the number and gave no reason for it. In milestone 9 the rule flagged three PRs, and the owner reviewed each of them at the milestone review anyway. No fault that the rule caught is on record. An empty `IGNORE_SIZE` also turned the rule off with no warning (#247, #292).

The owner: "Lines of code is not a usable metric for a well-defined scope, and lots of issues went over this limit."

## Decision

The gate drops the rule, with `MAX_LINES` and `IGNORE_SIZE`. `counts.sh` drops its column of product lines, for the same reason. An issue's size comes from its behaviour (ADR 0030).

The owner decided this. It is the first rule to go under ADR 0038, by the owner's decision, with no experiment.

## Options rejected

- **A larger limit:** any number is still a count of lines, not of scope.
- **Fix the empty `IGNORE_SIZE`, and keep the rule:** this mends a rule with no evidence that it earns its place.

## Consequences

- The locked tests of the rule retire.
- `.factory/config`, its template and the gate's spec lose the two settings.
- A large PR in a milestone still reaches the owner, in the milestone PR.

## Status

Accepted.
