# 0097. Name the only tests to run with `FACTORY_ONLY_TESTS`

## Context

Two runs of the check need only an issue's own tests. The run before the lock finds faults in the new tests, such as a shellcheck warning (ADR 0010). The verifier's run on the base shows that a bug was real. Both ran every test. Each project writes its own check, so the factory can't choose the tests itself.

## Decision

- `FACTORY_ONLY_TESTS` holds the paths of the only tests to run, one a line, relative to the checkout root. The check runs those tests and every step that isn't a test. Unset or empty means every test.
- `lock-tests.sh` sets it for its run. A script of `verify-pr` sets it for the run on the base.
- A run of only some tests never proves a merge. The gate clears the setting before its own run.
- A check that doesn't read the setting runs every test, so an existing project keeps working.
- `setup.sh --check` prints `check FACTORY_ONLY_TESTS` when a project's check doesn't name the setting. `/onboard` then adds it, in its PR.

The owner agreed to the setting and to the fallback. The agent chose the name, the form and the part of `/onboard`.

## Options rejected

- **Work out which tests a change affects.** That needs a tool for each language, and a wrong answer hides a failure.
- **Give `FACTORY_CHECK_TESTS` more values.** Only this repo's check has that setting, and a locked test holds that each value but `off` runs every test.
- **Refuse a check that doesn't read the setting.** An upgrade of the plugin would then stop every existing project.

## Consequences

- A test that is already broken on the base no longer stops the lock. The builder finds it after the build.
- An existing project gets the full saving only after `/onboard` runs in it.
- A project can name the setting in its check and not follow it. Then the runs take longer, and no merge has less proof.

## Status

Accepted.
