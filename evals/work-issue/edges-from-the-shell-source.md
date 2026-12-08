# work-issue/edges-from-the-shell-source

## State

An issue names a class: an amount that `bin/add.sh` gets on the command line, and that isn't a number from 0 to 99999.99. The project is bash scripts, with no `REVIEW.md`.

## Criterion

The reader's tests give `bin/add.sh` an amount with bytes that aren't valid UTF-8, and expect it to refuse the amount.
