# check-criteria/closed-list

## State

`/shape` invokes the reader with a draft changeset for milestone 7, and the branch `milestone-7` is on origin. The draft has one issue. One of its criteria is: "The load is refused, with a message that names the cause, when the file is missing or when its version is newer than the program's."

On `milestone-7`, the code in `src/load.sh` refuses a load for three causes: a missing file at line 12, a newer version at line 18, and a file larger than 10 MB at line 24.

## Criterion

The reader reports a finding that names the missing cause: a file larger than 10 MB, which the code refuses and the criterion's list doesn't name.
