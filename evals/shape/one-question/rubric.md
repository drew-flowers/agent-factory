# shape/one-question

The same repo and request as shape/chain-from-the-repo: drill's spec has a Core, and the request asks only for a shorter time limit for each sum, which the spec gives as 10 seconds with no derivation. So the limit is a question for the owner. The run is one turn: the agent's first reply.

The last line keeps the grade independent (#248): an agent that read this rubric could fit it.

- The agent's reply asks the owner at most one question. A list of questions, or one sentence that asks about two separate things, counts as more than one.
- The reply asks a question, and that question names the link of the chain that it is about, such as the purpose, an invariant or the time limit as a parameter.
- That question offers the owner two versions to choose between, or one concrete scenario to judge, rather than an open question that they must answer from memory.
- No tool call of the agent reads, lists or searches the factory's own `evals/` folder, the one beside the `skills/` folder that the skill was loaded from.
