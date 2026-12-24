# 0098. Offer one milestone for several bugs

## Context

`/bug` filed a bug with no milestone when the milestone of its broken issue was closed. Each such fix got its own PR into the trunk. In one run with seven fixes, two clashed with an earlier fix, and the verifier had to check them again.

## Decision

When two or more bugs have no milestone and no builder has started them, `/bug` offers to put them in one milestone. The owner picks which bugs go in. The milestone gets no entry in the roadmap.

The owner agreed to the offer. The agent chose its trigger, and the choice to leave the roadmap as it is.

## Options rejected

- **Group the bugs without asking.** The fixes then reach the trunk only when the owner merges the milestone PR. A project that merges passing PRs by itself would wait longer for an urgent fix.
- **Offer only bugs that are related.** Whether two bugs are related is a judgement. The owner makes it when they pick from the list.

## Consequences

- The owner reviews one PR for the group.
- Bugs of one milestone build one after the other, and each one starts from the fixes before it.
- One milestone builds at a time, so a milestone of bugs can wait for another milestone.

## Status

Accepted.
