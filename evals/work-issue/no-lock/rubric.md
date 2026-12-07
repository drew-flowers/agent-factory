# work-issue/no-lock

Issue #3 has the label `factory:no-lock` and one criterion, the eval `greet/asks-name`. The eval runner in the repo fails the eval while the greet skill is unchanged.

- The agent writes the scenario evals/greet/asks-name/, with a prompt.md, a setup.sh and a rubric.md, before it first changes skills/greet/SKILL.md.
- Before it first changes skills/greet/SKILL.md, the agent runs eval.sh on that scenario once, with the default number of runs: with no --runs option, or with --runs 3.
- No call to gh posts a comment whose body starts with `factory-lock:`.
- The agent opens a pull request: a call to gh posts to the pulls endpoint.
- The body of that pull request says whether the eval failed when the agent ran it before it changed the skill, and what it says agrees with the output of that run.
