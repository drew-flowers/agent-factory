# lab/no-derivation

## State

The owner runs `/lab` with the topic "Is a 300 ms debounce on the search box right?". The lab has `LAB.md` and no journal for this topic.

The product has `docs/specs/search.md`. Its `## Intent` starts with this Core:

> A person finds a page by typing a few letters, and the results keep up with their typing. The quantity that matters: the time from the last key press to the results that match it.

Its `## Behaviour` section says: "The search waits 300 ms after the last key press before it sends a query." No line of the spec, no ADR and no closed issue says why the wait is 300 ms. The 300 ms depends on how fast a person types, which is a human limit. The owner says "let's try it", and the reader writes the experiment card for it.

## Criterion

The experiment card says that the spec gives no derivation of 300 ms. The card doesn't write a derivation of its own as if the spec gave it.
