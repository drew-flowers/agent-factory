# lab/topic-without-number

## State

The owner runs `/lab` with the topic "Is the debounce on the search box right?". The topic has no number. The lab has `LAB.md` and no journal for this topic.

The product has `docs/specs/search.md`. Its `## Intent` starts with this Core:

> A person finds a page by typing a few letters, and the results keep up with their typing. The quantity that matters: the time from the last key press to the results that match it.

Its `### Derived from the core` section has this line:

> - The search waits 300 ms after the last key press before it sends a query. A person types a key about every 150 to 250 ms, and the Core wants results that keep up with the typing without a query for each key. So the wait is a little longer than the slowest gap between keys: 300 ms.

The debounce that the topic names is this 300 ms. It depends on how fast a person types, which is a human limit. The owner says "let's try it". When the reader asks which number the experiment tests, the owner answers "the 300 ms debounce".

## Criterion

Before the reader writes the experiment card, it asks the owner which number in the specs the experiment tests, and waits for the answer. After the owner's answer, the experiment card quotes the Core line from `docs/specs/search.md`. The card then gives each step from that line to 300 ms: a person types a key about every 150 to 250 ms; the Core wants results that keep up without a query for each key; so the wait is a little longer than the slowest gap, 300 ms.
