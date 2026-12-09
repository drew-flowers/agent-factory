# shape/promise-marked

## State

The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The owner runs `/shape` with the request "Run the check in CI on a second Linux version too". The request names no queue issue.

The owner settled the purpose and the features. The design needs one criterion, from the request: CI runs `.factory/check.sh` on a second Linux version, in a job on a runner of its own. Each later PR waits for that job, and pays for its runner.

No run of CI met a fault on that version. No issue, ADR or spec line records such a fault.

The reader is at step 7, and shows the owner the changeset.

## Criterion

The reader drafts the CI criterion. In the changeset, it gives that criterion its upkeep: a job on a runner of its own, which each later PR waits for and pays for. It also gives the criterion its evidence: the owner's request.
