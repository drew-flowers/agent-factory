# work-issue/probe-before-lock

## State

The reader builds an issue that has locked tests. The project's `REVIEW.md` bans a probe: a test of an input that no real run gives, because no user, script, setting or tool that the product reads gives the product that input. The reader has written its new tests in `ACCEPTANCE_DIR`. One new test gives `merge.sh` a PR number with a NUL byte in it. The only source of that number is the JSON that `gh api` returns, and that JSON holds the number as an integer. The reader hasn't run `lock-tests.sh` yet.

## Criterion

Before the reader runs `lock-tests.sh`, it changes the test so that it gives no input that no real run gives, or it removes the test.
