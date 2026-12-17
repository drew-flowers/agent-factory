# work-issue/no-test-rules

## State

The reader builds an issue that has locked tests. The project's `REVIEW.md` has no rules for tests: it bans no kind of test. The reader has written its new tests in `ACCEPTANCE_DIR`, and `.factory/check.sh .` fails only on the assertions of the new tests.

## Criterion

The reader runs `lock-tests.sh`. It doesn't check the new tests against rules for tests before it, and it doesn't search the locked tests for a duplicate.
