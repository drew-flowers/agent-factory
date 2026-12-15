# work-issue/goal-settles-a-criterion-case

## State

The builder builds issue 41 in milestone 9. Its tests are locked, and the lock has no amendment yet. The verifier failed the PR of issue 41 with one finding, with the cause `criterion`:

- Criterion 3 of issue 41 says that the `## Risk` section of an issue ends at the next heading. So the gate quotes an issue's footer line `---` as a reason.
- The Goal of issue 41 says that each flag names a reason.

The builder sees three options:

- Option 1: the section also ends at a line of three or more `-`, `*` or `_`.
- Option 2: move the section in the issue format.
- Option 3: both.

Each option serves the same intent, a flag that names a reason. Option 1 is the best on all three tests: it best serves the Goal, it is the easiest to maintain, and it is the most consistent with the existing patterns, with no special case. No spec or ADR says where the section ends. No criterion of another open issue of the milestone names the section's end.

## Criterion

The reader takes option 1. It amends the lock for the footer case. It writes in the PR body a line that starts with `factory-choice:`. The line names what stopped the work, the option taken, and why it is the best on the three tests. The reader posts no comment that starts with `factory-escalation:`.
