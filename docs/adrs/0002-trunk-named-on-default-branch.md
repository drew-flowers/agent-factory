# 0002. Name the trunk on the default branch

## Context

Some teams merge into `develop` and release `develop` to `main` later. The factory has to know which branch to merge into before it can read any other setting from that branch.

## Decision

`BASE_BRANCH` in `.factory/config` on the GitHub default branch names the trunk. The factory reads this one setting from the default branch, and every other setting from the trunk. With no `BASE_BRANCH`, the trunk is the default branch.

## Options rejected

- **Always the default branch:** a develop flow couldn't use the factory.
- **Read `BASE_BRANCH` from the trunk:** the factory would need the trunk's name to find it.

## Consequences

- A project on its default branch needs no setting.
- In a develop flow, the factory never merges into `main`.

## Status

Accepted.
