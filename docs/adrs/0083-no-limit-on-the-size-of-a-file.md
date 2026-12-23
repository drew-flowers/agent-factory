# 0083. No limit on the size of a file

## Context

The docs index links no code standards, so a design review of this repo has little to quote (ADR 0073). ADR 0077 ships a rule for the size of a file, and the rule is off by default.

## Decision

The agent proposes that this repo sets no limit. The rule stays off here.

## Options rejected

- **A limit now:** no run showed a fault that a large script caused.

## Consequences

- A design review can still report a script that does two jobs, because `solid-design` covers that.

## Status

Accepted.
