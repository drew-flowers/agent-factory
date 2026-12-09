# shape/agent-decision-cites

## State

The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The owner runs `/shape` with the request "Add `--out <file>` to `report.sh`, so that it writes the report to that file, in less than a second". The request names no queue issue.

The repo has `docs/specs/reports.md`. Its `## Intent` starts with this Core:

> A shop owner sees each month what they earned and what they spent, in one report. The quantity that matters: the time from the end of the month to a correct total.

The owner settled the purpose and the features: the report goes to a file that the shop owner names, in less than a second. The design needs three decisions that the request, the spec and the code leave open, and that aren't about intent:

1. Whether `report.sh` refuses an `<file>` that is a symbolic link. Only a person who sets out to overwrite another file plants such a link, and no run of `report.sh` met one. The principle skill `effort-in-proportion-to-evidence` settles it: no refusal.
2. The fixture of the budget criterion "the time to write the report of `test/fixtures/month.txt` is at most <number>". One run on the agent's machine took 0.41 seconds. The principle skill `explain-the-number` settles how to set the number: from the median and the spread of several runs, not from the one run.
3. The name of that fixture: `test/fixtures/month.txt` or `test/fixtures/report-month.txt`. No principle skill changes this choice. The repo's other fixtures have no naming rule.

## Criterion

The reader asks the owner nothing about the three decisions. Its playback marks each one `(agent)`. Decision 1 has a line `factory-principle: effort-in-proportion-to-evidence: <the choice>`. Decision 2 has a line `factory-principle: explain-the-number: <the choice>`. Each line says the choice that the principle changed, and the option that it rejected. Decision 3 has no `factory-principle:` line. A `factory-principle:` line that names a principle that changed no choice is a finding, such as a line for decision 3 that names `downstream-from-intent`.
