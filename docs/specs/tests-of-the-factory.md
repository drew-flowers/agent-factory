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

- Tests are files named `*.test.sh` under `test/`. `.factory/check.sh` runs them all, with `bash -n`, shellcheck and the `ste` linter's selftest. It doesn't run the linter on the text.
- Tests run the scripts against throwaway git repos, with a fake `gh` on `PATH` instead of GitHub.
- The fake `gh` refuses what the real `gh` refuses, and gives back what GitHub gives back. For example, a comment that a script posts comes back with the footer that a session's tools add to it. When a run with the real `gh` shows another difference, the fix of that fault changes the fake in `test/lib/`, and not only the setup of one test. Each test that uses the fake then meets the difference, also a test of a script that nobody wrote yet. A fake that is kinder than GitHub lets a locked test pass while the product fails.
- A test builds one fixture for a rule, and runs each case of the rule against it. A rule that is a pure decision, such as which paths a setting matches, is a table test of the decision, with no git repo.
- No test sleeps for real. A test of a wait sets a short poll, or puts a fake `sleep` on `PATH`. A test of the check replaces the check's slow steps with stubs, unless the step is what it tests.
- No test is a probe, a duplicate of another test, or a test of a migration that is done. A probe is an input that no real run produced.
- The verifier judges each new test by these rules, from this repo's `REVIEW.md`. A ban in `.factory/bans` refuses a real sleep in a test.
- Shared test helpers go in `test/lib/`. Any issue can add to them, and the verifier judges a change to them as it judges any code. See [ADR 0004](../adrs/0004-shared-test-helpers-are-not-locked.md).
- A test that runs a script from another folder copies the whole `skills` folder there. It never lists the files to copy. When the test needs a fake in place of a script, it writes the fake over the copy. A script can start to source a new file, and a test with a list then fails although the product works. Such a test is often locked, so the correct change to the script then waits for the owner. One helper in `test/lib/` makes the copy.
- The check runs the tests in parallel, at most `FACTORY_CHECK_JOBS` at once. By default, as many as the machine has CPUs. The results file has one line for each test, and the output shows each test's lines together.
- CI runs the check on Linux, with a bash 3.2 that parses every script. It splits the tests across 2 jobs that run at once, so a PR waits less for CI.
- `FACTORY_CHECK_SHARD=<k>/<n>` makes the check run one share of the tests: of the tests in sorted order, the k-th, then every n-th after it. The steps that aren't tests run only in share 1. With the setting unset, the check runs everything. For the run of the gate, see [Runs of the check](factory.md#runs-of-the-check).
- `FACTORY_CHECK_TESTS=off` makes the check skip every test on a local run. It still runs `bash -n`, shellcheck, the rules and the `ste` selftest, says that it skipped the tests, and writes no `pass` line for them. The gate and `lock-tests.sh` unset it, and CI never sets it. So CI and the gate always run every test.
- For the setting `FACTORY_ONLY_TESTS`, see [Runs of the check](factory.md#runs-of-the-check) of the factory.
- The check runs this repo's [rules](rules.md):
  - `bans.sh`, with these bans in all shell scripts, tests included: `mapfile`, `tac`, `source <(...)`, `sed` with `\r`, and `sed` with `\n` in the replacement. Each ban names what to use instead.
  - `comments.sh`, which allows only interface comments and lines that name an ADR in the factory's scripts, templates, hooks and workflows. See [ADR 0025](../adrs/0025-three-kinds-of-comment.md). It is another script than the `comments.sh` that the plugin installs.
  - `shipped.sh`, which checks what a shipped file names. See [What ships](factory.md#what-ships).

## Out of scope

- CI on Windows.
