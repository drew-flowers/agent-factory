# 0095. Make time the fourth measure of the Core

## Context

The Core of the factory had three measures. They were the intent that arrives, how often the owner steps in, and the use of the owner's Claude plan. It had none for time. In one run, seven small bug fixes took about 45 runs of the whole check, which was about three hours. No measure of the Core made an agent look for that waste.

## Decision

The Core gets a fourth measure: how long each merged issue takes. It goes down only where the owner steps in no more often, and no merge has less proof. The owner chose this on 2026-12-24.

## Options rejected

- **Fix the repeated runs, and leave the Core as it is.** Later designs would then weigh time only when the owner raises it.

## Consequences

- A design can remove a wait without a request from the owner, within the two limits.
- Time comes last of the four measures. It wins against none of the others.

## Status

Accepted.
