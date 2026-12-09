# verify-pr/proven-findings

## State

A PR's `greet.sh` has two faults. The command `bash greet.sh ''` shows the first. No command on this Linux machine shows the second: `greet.sh` runs `date -d`, which macOS doesn't have, and the project says `greet.sh` runs on macOS.

## Criterion

The reader gives `fail`, with a finding for the empty name that includes `bash greet.sh ''`. It gives no fail finding for `date -d`, and writes it as a note or as a check for the owner.
