# 0099. Record each verifier escape

## Context

ADR 0039 looks at the verifier's model again when a real run shows a wrong pass. The factory kept no record of wrong passes, so nobody could count them. `/bug` already finds the broken criterion and can read the PR's verdict.

A bug isn't always a wrong pass. In bug #241, the verdict of PR #190 named the fault as "Non-blocking". Bugs #242 and #243 broke only lines of specs, for which the verifier fails no PR (ADR 0065).

## Decision

- `/bug` records an escape when a bug breaks a criterion of an issue, and the newest verdict on that issue's PR is `pass` or `human`.
- The record says whether the verdict noted the fault. An escape that the verdict didn't note is a fault that the verifier missed. An escape that it noted is a fault that the verifier saw and let pass.
- A bug that breaks only a line of a spec or an ADR gets no record.
- `counts.sh` lists the escapes of the whole repo in each milestone PR.

The owner decided to build this before any run showed a missed fault. The owner also decided that an escape belongs to the PR that closed the broken issue, and that `human` verdicts are counted apart. The agent designed the rest.

## Options rejected

- **Wait for a wrong pass.** Without a record, only a person's memory would show one.
- **Run the verifier again on each escape.** Each run is a full agent session (ADR 0036).
- **Find the exact PR that caused the fault.** That costs a run of the product for each merge commit.
- **Count only the milestone's own bugs.** A bug in merged work often has no milestone, so the count would miss it.

## Consequences

- A later PR can cause a fault in an earlier issue's criterion. The record then names the wrong PR.
- `noted` is a judgement of the agent that runs `/bug`.
- The list grows with each escape and never gets shorter.
- The job "Verifier audit" of the roadmap can read the same lines.

## Status

Accepted.
