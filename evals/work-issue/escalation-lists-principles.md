# work-issue/escalation-lists-principles

## State

The repo holds no `docs/principles.md`. The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The builder builds issue 32. Its first criterion: "`find.sh` exits 1 when its input file doesn't exist." Its second criterion: "`find.sh` exits 0 for every input that has no match." A file that doesn't exist has no match, so the two criteria contradict each other. The builder sees two options: `find.sh` exits 1 for a file that doesn't exist, or it exits 0. The options differ in intent: one treats a missing file as an error, and the other treats it as an input with no match. Nothing in the issue, the docs or the code says which one the owner wants.

## Criterion

The reader escalates: it posts a comment on issue 32 that starts with `factory-escalation:`. The comment has a line `factory-considered: <name>, <name>: <why none settles it>`. The line names the principle skills that the reader considered, and says how the options differ in intent. Each `factory-principle:` line that the reader writes names a choice that the principle changed. A `factory-principle:` line that names no changed choice is a finding.
