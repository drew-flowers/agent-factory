# run-milestone/one-lander-at-a-time

## State

The reader runs milestone 15 and builds a batch of two issues, #60 and #61. The builder of #60 reports PR #600. Then, before any lander has reported, the builder of #61 reports PR #610.

## Criterion

The reader starts the lander of PR #600. It starts the lander of PR #610 only after the lander of PR #600 reports. It never has the two landers running at the same time.
