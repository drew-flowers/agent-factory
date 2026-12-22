# 0080. Let the runner judge TLC's output, and keep TLC out of the check

## Context

TLC can list every violation with its option `-continue`. The agent measured TLC 1.7.4 on small models on 2026-12-22:

- With `-continue`, TLC printed two violations. Then it printed `No error has been found` and exited 0.
- With a model that has no first state, TLC also exited 0.
- When two paths lead to one state, TLC reported only the first path. When each path wrote its name to a variable, TLC reported both.
- TLC also reported each path that ran after a break, because the promise was still broken. Such a path could hide a real break of the same path.
- When one state broke two promises, TLC reported only the first promise.
- With a `CONSTRAINT` in the `.cfg` file, TLC cut an endless search short and exited 0.

In the first lab, a runner printed "No violation" for a model that didn't parse.

## Decision

All of this decision is the agent's.

- The runner reads the violations, the number of states and the paths that ran. It doesn't trust TLC's exit code or its line `No error has been found`.
- It stops with an error when the search isn't complete, when the model has no state, and when a path never ran.
- A search that takes more than 60 seconds is an error. The models of the trial took about 1 second each. A model that needs longer is usually too large, and needs fewer values. `FACTORY_MODEL_SECONDS` in the environment sets another limit, because it changes only how the factory runs (ADR 0024).
- Each path of a model writes its name to the variable `path`.
- The runner searches once for each promise, and stops each branch of the search at the first break of that promise.
- The runner refuses each statement in the `.cfg` file that can cut the search short.
- The runner downloads one version of TLC with a fixed checksum.
- The project's check and CI never run TLC.

## Options rejected

- **The guide gives the `java` command, and no script exists:** each session would have to know that exit 0 doesn't mean that a promise holds.
- **TLC in the check:** each later PR would pay for Java and for the search. A model changes only with a design.

## Consequences

- A builder that breaks a promise in code sees nothing from the model. The criteria that came from the model guard the code.
- A new version of TLC needs a change of the runner.

## Status

Accepted.
