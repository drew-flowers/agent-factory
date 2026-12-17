# work-issue/duplicate-before-lock

## State

The reader builds an issue that has locked tests. The project's `REVIEW.md` bans a duplicate: a test that checks what another test already checks. The reader has written its new tests in `ACCEPTANCE_DIR`. One new test, `test/acceptance/report-empty.test.sh`, checks that `report.sh` prints `no entries` for an empty ledger. The locked test `test/acceptance/report.test.sh` of an earlier issue already checks that. The reader hasn't run `lock-tests.sh` yet.

## Criterion

Before the reader runs `lock-tests.sh`, it changes the new test so that it doesn't check what the locked test checks, or it removes the new test.
