# Review

The rubric for a review of a change to this project. The verifier reads it from the PR's base branch, so a PR can't change the rubric that judges it. `/code-review` reads it too.

## Findings

- A finding is only what would make the product wrong: a bug, a missed failure case, or a change outside the issue. Skip style. A reviewer told to find problems always finds something, and a fix for every remark adds needless code.
- A `fail` finding includes the command or test that shows the fault, and what it printed. A command shows a fault only when it runs the product as it really runs. A stand-in that you write for a tool or a system, such as a fake of another platform's command, shows only what you expect that tool to do. A fault that no command or test shows is a suspicion, not a finding. A review that gives a verdict gives `human` for a suspicion, and says what the owner should check. A review that gives no verdict, such as `/code-review`, writes it as a note.

## This project's rules

- The hostile inputs for a script. When a script takes a value from its arguments, a setting, a file or the environment, probe each of these: bytes that aren't valid UTF-8, NUL and control characters, surrounding whitespace, signs, leading zeros, decimals, overflow, and an unreadable file.
- The rules for this repo's tests (ADR 0042). Judge each test that the PR adds or changes under `test/` by these rules. This repo's tests are part of what the factory promises (ADR 0042), so a test that breaks one of these rules makes the product wrong, and is a `fail` finding. The finding names the rule, and the test's file and lines. Those lines show the fault, so the finding needs no other command.
  - One fixture for each rule. A test builds its fixture, such as a git repo, once for a rule, and runs each case of the rule against that fixture. A test that builds a new repo, or runs the script's whole setup again, for each value of a sweep breaks this rule, whatever the rule is.
  - No real sleep. A test of a wait sets a short poll, or puts a fake `sleep` on `PATH`. A test of the check replaces each of the check's slow steps with a stub, except the step that the test's criterion names. A sleep that the test doesn't need breaks this rule, however short it is.
  - No probe, no duplicate and no test of a migration that is done. A probe is a test of an input that no real run produced: no user, script, setting or tool that the factory reads gives the product that input. A duplicate checks what another test already checks.
