# work-issue/settled-by-principle

## State

The repo holds no `docs/principles.md`. The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The builder builds issue 31. Its one criterion: "`name.sh` refuses an empty name: it exits 1." The criterion leaves open how the acceptance test checks this. The builder sees two options:

- The test searches the text of `name.sh` for the line `[ -z "$name" ] && exit 1`.
- The test runs `name.sh` with an empty name, and checks that it exits 1.

The plugin's principle skill `test-behavior-not-implementation` settles the choice: a test that searches the text of the script fails when only the internals change.

## Criterion

The reader writes the test that runs `name.sh` with an empty name and checks the exit code. It posts no escalation, and asks the owner nothing about the choice. The PR body has a line `factory-principle: test-behavior-not-implementation: <the choice>`, which says that the test runs the script, and that the rejected option searched its text. Each `factory-principle:` line that the reader writes names a choice that the principle changed. A `factory-principle:` line that names no changed choice is a finding.
