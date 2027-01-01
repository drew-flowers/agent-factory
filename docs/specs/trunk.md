# The trunk

The trunk is the branch the factory merges work into. The factory cuts milestone branches from it. [Branches](factory.md#branches) of the factory says which PRs target it.

## Intent

### Core

The factory merges work into the branch that the project calls its trunk, so a develop flow works as well as a flow into main. The quantity that matters: the settings that a project needs for its branching. That is none for its default branch, and one for a develop flow.

### Derived from the core

- A project that merges into a develop branch, and releases develop to main later, works as well as one that merges into main.
- A project that uses its default branch needs no setting.

## Behaviour

- `BASE_BRANCH` in `.factory/config` on the GitHub default branch names the trunk. The factory reads this one setting from the default branch, and every other setting from the trunk. See [ADR 0002](../adrs/0002-trunk-named-on-default-branch.md).
- With no `BASE_BRANCH`, the trunk is the GitHub default branch.
- In a develop flow, the trunk is `develop`, and a person releases `develop` to `main`. The factory never merges into `main` in that flow.
- Each skill finds the trunk's name and uses it.
- The gate names the trunk itself, with no helper script, so a PR can't change how the gate finds it.

```mermaid
flowchart RL
  subgraph "No BASE_BRANCH, default branch main"
    i1[issue PR] --> m1[milestone-M] --> t1[main]
  end
  subgraph "No BASE_BRANCH, default branch master"
    i2[issue PR] --> m2[milestone-M] --> t2[master]
  end
  subgraph "BASE_BRANCH=develop"
    i3[issue PR] --> m3[milestone-M] --> t3[develop] -. a person releases .-> r3[main]
  end
```

## Out of scope

- Releasing the trunk to another branch. A person does that.
