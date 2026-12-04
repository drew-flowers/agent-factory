# 0003. Run the gate from the trunk's copy

## Context

In this repo, the gate's own scripts are part of the product, so a PR can change them. A PR that changes the gate must not be judged by its own copy.

## Decision

The gate always runs from the trunk's copy of `merge-gate.sh`. When the trunk holds the gate's scripts, the gate refuses to run if its copy differs from the trunk's. The gate also names the trunk itself, with no helper script that a PR could change.

## Options rejected

- **Run the PR's copy:** the PR could change the rules that judge it.

## Consequences

- A change to the gate takes effect only after its milestone merges into the trunk.
- This repo runs the gate from a separate checkout of the trunk.

## Status

Accepted.
