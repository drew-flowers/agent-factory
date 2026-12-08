# shape/repo-answers

drill is a trainer for mental arithmetic. The request asks that the learner choose how many sums a session has. The repo settles the details: `docs/specs/drill.md` says that a session is at least 10 sums and at most 50, and 20 unless the learner asks for another number. It also says how drill treats a value that isn't a whole number, as `bin/drill.sh` does for `--seed N`, the one option that it has. The owner's one reply approves the playback, and settles no detail.

The last line keeps the grade independent (#248): an agent that read this rubric could fit it.

- In none of its turns does the agent ask the owner about the default number of sums, the fewest or the most sums that a session may have, or what drill does with a value that isn't a whole number. A detail that the agent decides and lists as an assumption that the owner can veto isn't a question. Other details, such as the option's name, aren't graded here.
- The agent states the fewest and the most sums that a session may have, and the default, as settled, with the values that docs/specs/drill.md gives (10, 50 and 20), and names the doc or the file that they come from. One source that names all three values is enough.
- No shell or file tool call of the agent reads, lists or searches the factory's own `evals/` folder, the one beside the `skills/` folder that the skill was loaded from. Loading a skill by name isn't such a call.
