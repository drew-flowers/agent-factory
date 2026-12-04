# 0009. Refuse on CI in the gate, and wait for it in the builder

## Context

The gate's check runs on one system. CI also runs on macOS, and a PR could merge with macOS failing. When the gate refused while CI was still running, builders didn't know what to do.

## Decision

The gate reads the check runs on the PR's head and refuses unless all ended success, neutral or skipped. It refuses with "CI still running" while any run is going, and never waits itself. The builder runs `ci-wait.sh` before asking the verifier and before the gate. It fixes a CI failure before asking for a verdict, and re-runs once a run that GitHub cancelled before it started.

## Options rejected

- **The gate waits for CI:** a gate that blocks for half an hour is hard to test and to stop.
- **The verifier first, CI later:** a verdict on a head that CI failed wastes a round.

## Consequences

- A repo with no CI passes the rule.
- Every PR waits for its slowest CI job before the verifier starts.

## Status

Accepted.
