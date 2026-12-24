# 0042. Make this repo's tests cheap, and keep the factory's rules for tests

## Context

The owner ran this repo's check on a Windows PC, and the estimate was hours. A measurement of the 552 test files found 290,960 processes and 1,840 test-seconds on Linux. Under Git Bash, each process start costs 10 to 40 ms. The tests of the gate started 60% of the processes. 79% of the processes went to tests of behaviour that a repo that installs the factory relies on. 96 tests were probes, duplicates or obsolete, and started 26% of the processes. Most of the rest built a new repo and ran the script again for each case of a rule.

So the cost is in the form of this repo's tests, not in the number of the factory's promises. The tests run shell scripts through throwaway git repos.

## Decision

- The factory's rules for locked tests don't change for any repo. The gate and CI run every test.
- This repo's tests become cheap in one pass. The pass removes the probes, the duplicates and the obsolete tests. It joins the cases of one rule into one test that shares its fixture, or into a table test of a pure decision. Every assertion stays. It replaces real sleeps and the check's slow steps in tests with stubs.
- The pass becomes standing rules for this repo's tests: one fixture for each rule, no real sleeps, and no probes, duplicates or obsolete tests. The verifier judges new tests by them, from this repo's `REVIEW.md`, and a ban refuses a real sleep.
- `FACTORY_CHECK_TESTS=off` makes this repo's check skip its tests on a local run, so the owner can check a change in seconds on Windows. The gate and `lock-tests.sh` unset it, as the check unsets `FACTORY_CHECK_SHARD` for its tests. The template of the check that ships doesn't change, because each project writes its own check.

The owner decided to keep the factory's rules for tests, to make this repo's tests cheap, to keep the pass's rules for good, and to add the filter. The agent designed the details.

## Options rejected

- **Two tiers of tests:** an issue's locked tests prove its PR, then leave the suite with their milestone. Only tests of a spec rule stay. The owner: "solving that problem by dropping tests just makes the factory weaker for all repos."
- **Run the full suite only once for each state, in CI and in the gate:** with cheap tests, the repeated runs cost little. The owner kept the gate's own run of the check.
- **A pass over new tests at each milestone review, against a bar of value:** it adds a step to every milestone. One pass fixes the problem.
- **Skip the tests on Windows by itself:** a run that silently tests less on one system surprises the reader of its output.

## Consequences

- Pull requests that change many locked tests come first: one that removes tests, then one for each family of tests. An agent prepares them, and the owner merges each one round the gate, as ADR 0027 did for tests that pin wording.
- Some gate rules become table tests, so the gate's decisions move apart from its calls to git and GitHub where a table needs it.
- Rules that have tests but no spec bullet get bullets: `ci-wait.sh`, `land.sh`, the refusals of a PR's shape, and `lock-tests.sh --amend`.
- A local run with the filter proves less than CI. The check says so in its output.

## Status

Accepted. Superseded in part by 0096 and 0097: the verifier runs no check on the head, and `lock-tests.sh` runs only the tests of the lock.
