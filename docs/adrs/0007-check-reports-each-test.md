# 0007. Have the check report each test's result

## Context

The gate used to trust the check's exit status. A check that skips a locked test, or runs none, could pass a PR.

## Decision

The gate gives the check a file path in `FACTORY_RESULTS`, outside the checkout, so a file committed in the PR can't stand in for the results. The check writes `pass <path>` or `fail <path>` for each test file. The gate refuses unless every locked test has a `pass` line, and refuses if there are no results. `ACCEPTANCE_TESTS` picks which locked files are tests.

## Options rejected

- **Trust the exit status:** it can't tell a skipped test from a passing one.
- **Results in a file in the checkout:** a PR could commit one.

## Consequences

- A project adopts the rule by changing its `check.sh`. `setup.sh`'s template shows how.
- A check that writes no results gets every PR refused.

## Status

Accepted.
