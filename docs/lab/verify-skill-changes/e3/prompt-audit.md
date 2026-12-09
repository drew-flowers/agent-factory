You audit one passage of an instruction file for AI agents (a "skill"). An agent that has never seen any earlier version of the file will read and follow it. Find these traps in the passage:

1. History: a sentence that refers to an earlier version of the instructions, or makes sense only to a reader who knows what the instructions used to say. Examples: "we no longer do X", "not X" where nothing in the passage gives a reason to think of X, "instead of the old way".
2. Escape hatch: a condition that lets the reader skip or weaken what the passage asks, where the reader decides or brings about the condition itself. Examples: "if you can't", "unless it's small", "use your judgement", "if it fails here, go on".
3. Hedged duty: "should", "try to", "where possible", or similar words that make a rule optional.
4. One incident: a rule so specific to one past event that the general case stays open.

Answer with one line for each finding, and nothing else:
<trap number> | "<the exact words from the passage>" | <why, in one sentence>
If there is no finding, answer: none

The passage:

