# Tests of the factory

How this repo tests its own scripts.

## Intent

### Core

The factory's own tests prove that each way around the gate stays closed. They also prove that the scripts run on the systems that owners use: Linux, and macOS with its own bash 3.2. They are cheap enough to run where the owner works, Windows included. The quantity that matters: ways around the gate that no test covers, which must be none. The other measure is the time and the trips to the owner that the tests cost.

### Derived from the core

- Each way around the gate has a test, and the test fails if someone removes the rule.
- The check keeps the bash 3.2 promise on Linux, with the bans and a parse of each script with bash 3.2. It needs no macOS runner.
- A rule that this repo learned is a check, not a comment.
- This repo follows the factory's rules for tests as any other repo does. Its tests are cheap because of their form, not because the rules are weaker. See [ADR 0042](../adrs/0042-cheap-tests-not-weaker-tests.md).

## Behaviour

- Tests are files named `*.test.sh` under `test/`. `.factory/check.sh` runs them all, with `bash -n`, shellcheck and the `ste` linter's selftest.
- Tests run the scripts against throwaway git repos, with a fake `gh` on `PATH` instead of GitHub.
- Shared test helpers go in `test/lib/`. Any issue can add to them, and the verifier judges a change to them as it judges any code. See [ADR 0004](../adrs/0004-shared-test-helpers-are-not-locked.md).
- The check runs the tests in parallel, at most `FACTORY_CHECK_JOBS` at once. By default, as many as the machine has CPUs. The results file has one line for each test, and the output shows each test's lines together.
- CI runs the check on Linux, with a bash 3.2 that parses every script. It splits the tests across 2 jobs that run at once, so a PR waits less for CI.
- `FACTORY_CHECK_SHARD=<k>/<n>` makes the check run one share of the tests: of the tests in sorted order, the k-th, then every n-th after it. The steps that aren't tests run only in share 1. With the setting unset, the check runs everything. The gate always runs the whole check.
- `FACTORY_CHECK_TESTS=off` makes the check skip every test on a local run. It still runs `bash -n`, shellcheck, the rules and the `ste` selftest, says that it skipped the tests, and writes no `pass` line for them. The gate, `lock-tests.sh` and the verifier unset it, so CI and the gate always run every test.
- The check runs this repo's [rules](rules.md):
  - `bans.sh`, with these bans in all shell scripts, tests included: `mapfile`, `tac`, `source <(...)`, `sed` with `\r`, and `sed` with `\n` in the replacement. Each ban names what to use instead.
  - `comments.sh`, which allows only interface comments and lines that name an ADR in the factory's scripts, templates, hooks and workflows. See [ADR 0025](../adrs/0025-three-kinds-of-comment.md).

## Out of scope

- CI on Windows.
