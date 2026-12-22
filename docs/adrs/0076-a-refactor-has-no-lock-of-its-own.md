# 0076. Give a refactor no lock of its own

## Context

The gate refuses a code PR with no lock. A refactor changes no behaviour, so it has no new behaviour to test. Some refactors must also change a locked test. When a locked test names a class, a compiled language builds neither the old test with the new code nor the reverse. So both changes must be in one PR.

## Decision

- The label `factory:refactor` marks an issue that changes structure and no behaviour. The gate accepts its PR with no lock.
- A PR that changes nothing in `ACCEPTANCE_DIR` merges into the milestone branch on a pass, and the gate flags it.
- A PR that changes a file in `ACCEPTANCE_DIR` waits for the owner's merge, into a milestone branch too. The issue's `## Locked tests` names each such file, and the gate refuses a change to any other.
- A verdict on a refactor is also `fail` when a run shows that a behaviour changed, or when a changed locked test expects another value or loses an assertion. This adds two cases to the list of ADR 0065.

The owner chose who merges a changed locked test: "1 is fine". The rest is the agent's.

## Options rejected

- **The owner approves the list of files at gate 2, and the verifier judges the change.** The proof that a refactor broke nothing would then rest on a model's judgement.
- **A new test for each refactor.** It would pass before the change, so it proves nothing.

## Consequences

- The owner merges one PR inside the milestone for each refactor that changes a locked test. `/shape` groups such changes into as few issues as it can.
- A behaviour that no test covers can change in a refactor. The verifier's probes are the only guard.

## Status

Accepted.
