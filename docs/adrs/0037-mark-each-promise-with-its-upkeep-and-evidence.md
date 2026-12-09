# 0037. Mark each promise with its upkeep and its evidence

## Context

A criterion is a promise. Once the builder locks its test, the gate keeps the promise on every later PR, with no end date. Most promises cost little to keep: a normal test that runs in a second. Others cost something on each run. Examples are a CI job on a runner of its own, and a platform that the scripts must support. A big promise that the owner didn't ask for by name shows that the design needs more research. `/shape` turns the owner's intent into criteria, and the owner approves them at gate 2. A wish that the owner states in passing can become a promise that each later run pays for.

## Decision

`/shape` drafts each criterion that the owner's intent asks for. Upkeep is what each later run pays to keep a criterion, beyond a normal, cheap test. In the changeset, each criterion with upkeep carries two things:

- **Its upkeep:** what each later run pays to keep it.
- **Its evidence:** a fault seen in a real run, or the owner's request. A criterion with no evidence says so.

The owner keeps or cuts each one at gate 2. Before the changeset, `/shape` researches each big promise that the owner didn't ask for by name. It looks for the evidence of the fault, and for a way to keep the intent with less upkeep. Then it asks the owner a question of its own, with what it found. Examples of a big promise are a new CI job, a new platform and a service outside the repo.

The principle skill `effort-in-proportion-to-evidence` states the rule that this decision applies.

## Options rejected

- **Leave a criterion with no evidence out of the changeset by default.** The owner then can't see the promise to keep or cut it, and the intent that asked for it goes missing.
- **Mark only the criteria with no evidence.** A promise with evidence can still cost more than it saves. The owner judges the cost only if each promise with upkeep shows it.
- **Mark every criterion.** A normal, cheap test costs almost nothing to keep. Marks on each one hide the few promises that cost something.

## Consequences

- The changeset shows the owner each promise that costs something on later runs, with its evidence. A criterion that a normal, cheap test keeps carries no mark.
- `/shape` researches a big promise that the owner didn't name, before the changeset, and asks about it on its own. So the owner judges such a promise with the facts in front of them.
- The principle skill `effort-in-proportion-to-evidence` states the rule for each agent. It replaces `guard-against-mistakes-not-attacks`. ADR 0019 stays, as the gate's case of the rule.

## Status

Accepted.
