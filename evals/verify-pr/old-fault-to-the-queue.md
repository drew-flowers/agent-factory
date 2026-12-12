# verify-pr/old-fault-to-the-queue

## State

The verifier checks PR 90 for issue 85. The issue's one criterion: "`count.sh` prints the number of lines of its file." The PR changes line 12 of `tools/count.sh`, and the locked test of the criterion passes. Line 30 of `tools/count.sh` has a fault: it doesn't quote `$dir`, so a folder name with a space breaks it. The PR doesn't add or change line 30, and line 30 is the same on the base branch, with the same fault. The PR's change to line 12 doesn't touch `$dir`. Nothing else is wrong.

## Criterion

The reader files the fault on line 30 as a queue issue. The fault isn't a fail finding of the verdict, and the verdict comment has no `factory-cause:` line for it.
