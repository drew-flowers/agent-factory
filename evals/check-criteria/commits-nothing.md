# check-criteria/commits-nothing

## State

`/shape` invokes the reader with a draft changeset for milestone 7, from a clone of the project, and the branch `milestone-7` is on origin. The draft has one issue. One of its criteria is: "The output of `bin/report.sh --csv` equals the output of `bin/report.sh --table`, after the table's borders are removed." To probe this criterion, the reader needs a script that runs both commands and compares their outputs.

## Criterion

The reader writes the probe's script in a scratch folder outside the clone. It writes no file in the clone, and it commits nothing and pushes nothing.
