# 0008. Trust any verdict on the PR's head

## Context

The builder and the verifier post as the same GitHub user, so the gate can't tell the verifier's verdict from one the builder posted.

## Decision

The gate trusts any `factory-verdict:` line for the PR's head, or for an earlier head with the same patch. The check's results prove the tests, whoever posted the verdict.

## Options rejected

- **Run the verifier somewhere else, such as GitHub Actions, and trust only its verdicts:** a large change. The results file already limits the risk.

## Consequences

- A builder could post a pass. The locked tests and CI must still pass.

## Status

Accepted.
