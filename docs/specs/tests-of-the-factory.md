# Tests of the factory

How this repo tests its own scripts.

## Intent

- Each way around the gate has a test, and the test fails if someone removes the rule.
- The scripts work on the systems owners use: Linux, and macOS with its own bash 3.2.

## Behaviour

- Tests are files named `*.test.sh` under `test/`. `.factory/check.sh` runs them all, with `bash -n`, shellcheck and the `ste` linter's selftest.
- Tests run the scripts against throwaway git repos, with a fake `gh` on `PATH` instead of GitHub.
- Shared test helpers go in `test/lib/`. Any issue can add to them, and the verifier judges a change to them as it judges any code. See [ADR 0004](../adrs/0004-shared-test-helpers-are-not-locked.md).
- CI runs the check on Linux, and on macOS with `/bin/bash` 3.2 first on `PATH`.

## Out of scope

- CI on Windows.
