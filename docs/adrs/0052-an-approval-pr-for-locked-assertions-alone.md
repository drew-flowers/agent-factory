# 0052. Let an approval PR change locked assertions alone

## Context

ADR 0046 gives **Needs** to an option that needs a new behaviour in another issue. In milestone 12, a builder of #393 found an option that needed only a change to locked assertions of closed issues (#417). The code already gave the value that the option chose. Such an option got no **Needs**. If the owner chose it, a builder got the decision and couldn't change another issue's locked tests. So it would escalate again, and one decision would cost the owner two approvals.

## Decision

- **Needs** names a new behaviour, each locked assertion that must stop pinning a value, or both.
- When the chosen option needs only locked assertions, `run-milestone` opens the approval PR as ADR 0046 says. The PR holds the changed assertions and the change to the docs, and no drafted issue. After the owner merges it, the blocked issue goes to a fresh builder with its decision.

The agent proposed this, and the owner agreed with the design.

## Options rejected

- **The builder changes the other issues' assertions.** A locked test changes only by the owner's merge, so the lock keeps its promise.
- **A follow-up issue with no new behaviour.** It has nothing to build, and it costs one more round.

## Consequences

- Each decision still costs the owner one approval.

## Status

Accepted.
