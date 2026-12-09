# 0038. Let real runs decide whether a rule stays

## Context

ADR 0031 kept the measurement of the factory's rules, and chose a harness to make it. The harness built 4 to 6 closed issues and one milestone again, in throwaway copies of the repo, three times for each variant. A variant removed or changed one rule. No rule could go without a result from the harness.

Each result costs many full builds with real agent sessions. That is the same fault that made the factory stop using evals (ADR 0036): an experiment that costs more than the mistake it guards against. The owner: "The risk is possibly needing to redo an issue, which is cheaper price than what the ADR had proposed."

## Decision

- The harness goes: `bench/`, its variants and its tests.
- A rule stays while real runs show the fault that it guards. The evidence is the causes and counts of failed verdicts (ADR 0026), and the queue issues that real runs file.
- A rule leaves by the owner's decision, when nothing shows that it still earns its place. No experiment comes first. If the removal was wrong, the factory builds an issue again.
- Each queue issue still records its source: a real run, a probe or a reading. `/shape` still ranks evidence from real runs first. These parts of ADR 0031 stay.

The owner decided to remove the harness, and that evidence from real runs replaces it.

## Options rejected

- **Keep the harness, and run it less often:** each run still costs many builds, and nothing shows that a rule's removal needs one.
- **A cheaper experiment, such as one issue built again:** one build is too few runs to tell a rule's effect from the noise. It costs tokens and proves little.
- **Keep every rule:** the rules cost each run something, and some compensate for models that are gone.

## Consequences

- Removing a rule costs a decision, not tokens. The first case is `MAX_LINES` (ADR 0041).
- A rule no longer records a reason for the harness.
- The principles of milestone 11 grow and shrink from the counts of real runs, not from the harness.
- The Benchmark job of "Runs on a schedule" can't reuse the harness. It needs a design of its own.

## Status

Accepted. Supersedes 0031.
