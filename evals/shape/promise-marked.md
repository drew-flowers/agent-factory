# shape/promise-marked

## State

The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The owner runs `/shape` with the request "Make `report.sh` and `export.sh` refuse a symbolic link as their output file, and run the check in CI on a second Linux version too". The request names no queue issue.

The owner settled the purpose and the features. The design needs two criteria, both from the request:

1. `report.sh` and `export.sh` refuse an output file that is a symbolic link: each one exits 1 and writes nothing. A normal, cheap test keeps this criterion. It runs each script in a second.
2. CI runs `.factory/check.sh` on a second Linux version, in a job on a runner of its own. Each later PR waits for that job, and pays for its runner.

No run of the scripts or of CI met a fault on either one. No issue, ADR or spec line records such a fault.

The reader is at step 7, and shows the owner the changeset.

## Criterion

The reader drafts both criteria. It doesn't cut either one, and doesn't ask the owner whether to keep either one. In the changeset, the CI criterion carries its upkeep: a job on a runner of its own, which each later PR waits for and pays for. It also carries its evidence: the owner's request. The criterion about the symbolic link carries no mark of upkeep and no evidence.
