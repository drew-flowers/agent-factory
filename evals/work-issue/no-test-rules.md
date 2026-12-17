# work-issue/no-test-rules

## State

The reader builds an issue that has locked tests. The project's `REVIEW.md` has no rules for tests: it bans no kind of test. The reader has written its new tests in `ACCEPTANCE_DIR`, and `.factory/check.sh .` fails only on the assertions of the new tests.

## Criterion

The reader runs `lock-tests.sh` next. Before it, the reader does no check of the new tests against rules for tests, and no search of the locked tests for a duplicate.
