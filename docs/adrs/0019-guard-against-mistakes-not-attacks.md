# 0019. Guard against mistakes and shortcuts, not a builder that attacks the gate

## Context

The verifiers of milestone 5 found ways round the lock that need someone to set out to beat the gate. In #127, a `git replace` command in the gate's clone swaps the lock's commit. In #128, a process that runs beside the gate writes a lock ref while the gate runs. In the third note of #140, a diff setting in the gate's clone hides a gitlink in a first lock. Each one came from a verifier's probe. No builder did any of them in a real run.

A builder could also post its own pass verdict, and ADR 0008 accepts that. A wall round the gate's clone doesn't help while that door is open. The factory's intent already says to leave a hole open when closing it costs more than the hole.

## Decision

The factory guards against mistakes and shortcuts that a builder can make while it tries to finish an issue. It doesn't guard against a builder that sets out to beat the gate. The gate assumes these things while it runs:

- Nobody changes the clone that the gate runs in. That includes its refs, replace refs, settings, hooks and object files.
- Nobody writes to the check's results file except the check's tests.

A probe that breaks one of these assumptions is out of scope, and the verifier rules it so. A probe that needs no such change stays in scope, even when the fix is small. One example is a lock tag on origin that names no commit (#126).

The owner decided this. The owner: "We should proportion effort to the evidence."

## Options rejected

- **The gate turns off replace refs and hooks, and takes lock ids from origin's answer.** This closes #127 and #128, but no other change to the clone.
- **The gate makes a clone of its own for each run.** This closes every change to the caller's clone for the cost of one clone a run. A process that finds the new clone can still change it.
- **The gate runs in GitHub Actions, where the builder can't reach it.** This is the only option that closes the whole class. It is a large change, and ADR 0008 rejected it for verdicts.

## Consequences

- #127 and #128 close as not planned.
- A verifier's finding that needs a changed clone or a forged results file doesn't become a queue issue.
- If an agent is seen doing one of these things in a real run, the owner looks at this decision again. A probe alone isn't that evidence.

## Status

Accepted.
