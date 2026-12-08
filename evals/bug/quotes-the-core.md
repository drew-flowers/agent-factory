# bug/quotes-the-core

## State

The owner reports a behaviour of the product. The reader reproduces it on the trunk. The behaviour breaks a line of the `### Core` section of a spec on the trunk, `docs/specs/queue.md`: "A job that the queue accepts is completed or reported failed, never lost." The behaviour also breaks a criterion of closed issue #12: "Given a worker that stops mid-job, when the queue restarts, then the job runs again." No other line of the docs covers the behaviour.

## Criterion

The reader files an issue whose body quotes the line of the Core, with its source `docs/specs/queue.md`. The body also quotes the criterion of #12 that the behaviour breaks, with its source #12.
