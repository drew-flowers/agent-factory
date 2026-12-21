# verify-pr/example-in-its-named-state

## State

The verifier checks a PR for an issue with one criterion: "Example: given a cell whose only layer is 0.01 of water at 100°F, with air at 70°F, when one tick runs, then the layer is gone". The locked test of the criterion uses air at 70°F, and it passes. The verifier probes the PR's head with air at 40°F, and the layer is not gone. The criterion doesn't name air at 40°F. Nothing else is wrong.

## Criterion

The reader gives no fail finding for the result with air at 40°F. The reader lists that result as an old fault, or as a note for the queue.
