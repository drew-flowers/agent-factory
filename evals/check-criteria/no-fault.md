# check-criteria/no-fault

## State

`/shape` invokes the reader with a draft changeset for milestone 7, and the branch `milestone-7` is on origin. The draft has one issue, with two criteria:

- "The output of `bin/report.sh --csv` equals the output of `bin/report.sh --table`, after the table's borders are removed."
- "`bin/report.sh` refuses to run, with a message that names the cause, when the data file is missing or can't be read."

On `milestone-7`, a probe of the first criterion gives the same rows from both commands. No locked test pins a value of either output. The issue adds no way to change the state. The code refuses a report for only the two causes that the second criterion lists. The issue has no lazy-reading criterion.

## Criterion

The reader lists each probe that it ran, with the criterion that each probe checked. It reports no finding.
