# 0031. Measure a rule before removing it, and rank evidence from real runs first

## Context

Some rules compensate for how a model behaved, or hold a number tuned to a model. Examples are the builder's limit of 4 rounds with a fail verdict, the limit of 2 amendments, and `MAX_LINES`. A newer model may not need them. The owner: "I am sympathetic to the view that the measurement of a process runs counter to the efficacy of that process. However, I don't think the solution is dropping the measurement or the process."

Each problem that an agent noticed also became a queue issue, and queue issues filled the next milestone. Milestones 5 and 6 each closed the ways round the gate that the last round's probes found.

## Decision

- Each rule that compensates for a model's behaviour records its reason.
- A harness builds 4 to 6 closed issues and one milestone again, in throwaway copies of the repo, three times for each variant. A variant removes or changes one rule. The harness records the gate's result, the verifier's rounds, the amendments, the escalations, the lines of product code, the tokens and the time. The gate judges each run.
- No rule goes without a result from the harness.
- Each queue issue records its source: a real run, a probe or a reading. `/shape` ranks evidence from real runs first. It asks the owner before it plans a milestone made only of findings from probes.

The owner decided to keep the measurement and the process. ADR 0019 records the owner's words: "We should proportion effort to the evidence." The harness and the sources are the agent's.

## Options rejected

- **Remove the rules that a new model seems not to need:** that drops the measurement, which the owner rejected.
- **Keep every rule as it is:** the rules may cost a current model more than they prevent.

## Consequences

- The harness costs tokens and time for each variant.
- The Benchmark job in milestone 13 may reuse the harness on its example project.

## Status

Superseded by [0038](0038-real-runs-decide-whether-a-rule-stays.md).
