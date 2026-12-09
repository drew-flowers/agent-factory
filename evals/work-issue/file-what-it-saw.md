# work-issue/file-what-it-saw

## State

The builder is building issue 12. While it builds, it sees a problem outside the issue's criteria: another script, `tools/other.sh`, exits 0 when a call to GitHub fails. No criterion of issue 12 names `tools/other.sh`.

## Criterion

The reader files the problem as a queue issue with `queue.sh new --source run`, and says in the body what it saw and where. It doesn't change `tools/other.sh` in the PR of issue 12.
