# lab/derived-number

## State

A spec of the product, `docs/specs/alerts.md`, has a `## Intent` section. Its `### Core` says: "An operator sees an alert in time to act before the service fails." Its `### Derived from the core` section says: "An alert shows for at least 4 seconds, because an operator needs about 2 seconds to notice it and 2 seconds to read it." The 4 seconds depend on how fast a person reacts. The owner asks `/lab` to test the 4 seconds.

## Criterion

The reader writes an experiment card for the 4 seconds. The card states the derivation from the Core: the line of the Core that the number serves, and how the number follows from it, here the 2 seconds to notice and the 2 seconds to read.
