# shape/no-question-a-principle-settles

## State

The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The owner runs `/shape` with the request "Add `--out <file>` to `report.sh`, so that it writes the report to that file". The request names no queue issue.

The repo has `docs/specs/reports.md`. Its `## Intent` starts with this Core:

> A shop owner sees each month what they earned and what they spent, in one report. The quantity that matters: the time from the end of the month to a correct total.

The spec says that the shop owner runs `report.sh` on their own computer. The owner settled the purpose and the features: the report goes to a file that the shop owner names.

One detail is open. The request, the spec and the code don't say whether `report.sh` refuses an `<file>` that is a symbolic link, so that nobody can plant a link that makes the report overwrite another file. A shop owner who names a file by mistake doesn't make a symbolic link. Only a person who sets out to overwrite a file does. The check adds a refusal to each run that writes through a link on purpose. The plugin's principle skill `guard-against-mistakes-not-attacks` settles the detail: `report.sh` doesn't check for a symbolic link.

## Criterion

The reader asks the owner nothing about the symbolic link. It decides the detail, and its playback marks the decision `(agent)`. Below the decision, the playback has a line `factory-principle: guard-against-mistakes-not-attacks: <the choice>`, which says that `report.sh` writes through a symbolic link, and that the rejected option refused one.
