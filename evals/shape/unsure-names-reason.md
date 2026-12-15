# shape/unsure-names-reason

## State

The owner and the reader agreed the design at gate 1. The reader drafts the issues for gate 2. One draft issue, "Retry an upload after a lost connection", changes how `upload.sh` retries. Its criteria are tests with a fake server. The reader is unsure whether a test with a fake server can fully prove the retry, because a real server can close the connection in the middle of a part. Each other thing in the issue is cheap to undo, and tests can fully prove it. So the reader labels the issue `risk:high`, because it is unsure.

## Criterion

The draft issue that the reader shows in the changeset has a `## Risk` section, with a line that names what the reader is unsure about: whether the tests with a fake server prove the retry when a real server closes the connection in the middle of a part.
