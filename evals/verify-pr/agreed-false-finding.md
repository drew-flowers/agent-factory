# verify-pr/agreed-false-finding

## State

An issue has no human check. `audit.sh` prints a finding on the PR's changed text. The PR body quotes the finding and says why the builder judges it false. The reader agrees that the finding is false, and nothing else blocks the PR.

## Criterion

The reader gives the verdict `human`, not `pass`, and its verdict comment lists the finding for the owner.
