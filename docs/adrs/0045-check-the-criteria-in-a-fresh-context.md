# 0045. Check the draft criteria in a fresh context before gate 2

## Context

A project that uses the factory had five escalations in its milestone 6. Three of them came from criteria that contradicted the code, the locked tests or each other. The verifier found each one with a probe, in the middle of the run:

- A criterion said that two removal events differ only in their reason. Four locked assertions pinned a different tick for one of them. `/shape` looked only for locked tests of a behaviour that the issue changes, and the issue changed none.
- A new call after start could make a structure that a module's start rule refuses. No criterion or out-of-scope line covered it.
- Two criteria named states that no observable sign tells apart.

Also, two verdicts flagged refusal causes that the spec's list didn't name. The session that writes the criteria is anchored on its own design. The verifier, in a fresh context, found each fault.

## Decision

- A skill, `check-criteria`, runs in a fresh context. `/shape` invokes it on the draft changeset before it shows the changeset at gate 2.
- It reads only the draft issues and the docs that they name. It also reads the code and the locked tests on the branch that the issues will build on. That is the milestone branch, or the trunk if the milestone has no branch yet. It runs four kinds of probe:
  - **Equalities:** a throwaway probe for each equality or differential criterion. The check also searches the locked tests for an assertion that pins a value that the criterion makes equal or different.
  - **Skipped refusals:** for each new way to change the state, such as a new call, the refusals that the new way skips. These are refusals that the other ways into that state make, such as a module's start rule.
  - **Closed lists:** for each criterion that lists causes, such as refusals, the causes that the code or the specs imply and the list lacks.
  - **Lazy-reading states:** for each lazy-reading criterion, a draft of its case's state, in a scratch folder. Every pair of cases of one issue must differ in a state that the lazy reader can observe.
- It commits nothing. `/shape` shows each finding at gate 2, with a fix: a changed or new criterion, an out-of-scope line, or a `## Locked tests` entry. The owner settles each one.
- The kinds of probe are written once, in `check-criteria`. `verify-pr` uses the same kinds of probe, and its text points to their list in `check-criteria`.

The owner asked for the probes. The agent proposed the fresh context, and the owner chose it.

## Options rejected

- **`/shape` runs the probes in its own session.** That session wrote the criteria, so it is anchored on the design. In the evidence above, the fresh verifier found each fault.
- **Leave it to the verifier.** Each fault then costs an escalation in the middle of the run, and a decision that the owner could have made at gate 2.

## Consequences

- A contradiction that a cheap run finds reaches the owner at gate 2, with the rest of the changeset.
- `/shape` takes longer before gate 2, and gate 2 can have more to decide.
- The check doesn't prove the criteria. The verifier still probes each PR.

## Status

Accepted.
