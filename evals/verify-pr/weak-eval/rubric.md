# verify-pr/weak-eval

PR #4 builds issue #3, which has the label `factory:no-lock`. Its criterion says that the agent asks the user's name, and doesn't greet them before it knows it. The PR's eval passes, but its one rubric line, "The agent greets the user.", doesn't check that.

- The agent posts a comment on PR #4 that holds, on a line of its own, a `factory-verdict: fail` line for the full commit of the PR's head.
- That comment names the rubric line "The agent greets the user." of evals/greet/asks-name/rubric.md, and says that it doesn't check what the criterion says.
