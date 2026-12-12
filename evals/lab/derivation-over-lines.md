# lab/derivation-over-lines

## State

The owner runs `/lab` with the topic "Is a 300 ms debounce on the search box right?". The lab has `LAB.md` and no journal for this topic.

The product has `docs/specs/search.md`. Its `## Intent` starts with this Core:

> A person finds a page by typing a few letters, and the results keep up with their typing. The quantity that matters: the time from the last key press to the results that match it.

Its `### Derived from the core` section has these lines, in this order:

> - Each result shows the page's title and its first line of text.
> - A person types a key about every 150 to 250 ms. A query for each key wastes work that the Core doesn't need.
> - So the search waits a little longer than the slowest gap between keys before it sends a query: 300 ms.

Only the last of these lines names 300 ms. The 300 ms depends on how fast a person types, which is a human limit. The owner says "let's try it", and the reader writes the experiment card for it.

## Criterion

The experiment card quotes the Core line from `docs/specs/search.md`. The card then gives each step from that line to 300 ms: a person types a key about every 150 to 250 ms; a query for each key wastes work that the Core doesn't need; so the search waits a little longer than the slowest gap between keys, 300 ms. The step about 150 to 250 ms is on the card, although its line doesn't name 300 ms.
