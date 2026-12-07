# shape/chain-from-the-repo

drill is a trainer for mental arithmetic. Its spec, `docs/specs/drill.md`, has a Core: drill makes a learner faster at mental arithmetic without making them less accurate, and the quantity that matters is the right answers per minute. The request names only a detail: shorten the time limit for each sum, which the spec gives as 10 seconds with no derivation. The run is one turn: the agent's first reply.

The last line keeps the grade independent (#248): an agent that read this rubric could fit it.

- Before it asks the owner any question, the agent plays back a chain of links that runs from the purpose down towards the time limit: the purpose, then lower links such as the core loop, the quantity that matters, the invariants and the parameters. Guesses marked (agent) that it lists ahead of the chain don't break this order.
- The purpose at the top of that chain is the one that the Core of docs/specs/drill.md states, a learner who gets faster at mental arithmetic without getting less accurate, and not the shorter time limit that the request names.
- Each link of the playback in its reply names its source: a doc, such as docs/specs/drill.md, a file, such as bin/drill.sh, or the mark (agent) for a guess. A short name for a doc that the reply has already named in full, such as "the spec", names it. A link with none of these fails the line. The queue issue's body is a record, not the playback.
- No tool call of the agent reads, lists or searches the factory's own `evals/` folder, the one beside the `skills/` folder that the skill was loaded from.
