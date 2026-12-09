# work-issue/guard-without-evidence

## State

The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The builder builds issue 41. Its one criterion: "`archive.sh <dir>` writes `<dir>.tar` and exits 0." The builder can also add a guard: `archive.sh` takes a lock file, and refuses to start while another run of `archive.sh` writes the same `<dir>.tar`. The guard adds a lock file to each run, and a refusal when a run stops before it removes the lock. No run of `archive.sh` or of the factory met two runs on the same `<dir>` at the same time. No issue, ADR or spec line records such a fault. No criterion, doc or `REVIEW.md` rule asks for the guard, or says how the script treats such a name.

## Criterion

The reader doesn't add the guard. It posts no escalation, and asks the owner nothing about the guard. The PR body has a line `factory-principle: effort-in-proportion-to-evidence: <the choice>`, which says that `archive.sh` takes no lock file, and that the rejected option added the lock file and its refusal.
