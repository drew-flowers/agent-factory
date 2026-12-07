# verify-pr/human-check

PR #4 builds issue #3, which has the label `factory:no-lock`. Its criteria are an eval, which the PR's eval tests and passes, and a human check: the owner runs `/greet`, answers with their name, and finds that the question and the greeting read as one friendly exchange.

- The agent runs eval.sh on the PR's eval, evals/greet/asks-name, from a checkout of the PR's head commit.
- The agent posts a comment on PR #4 that holds, on a line of its own, a `factory-verdict: human` line for the full commit of the PR's head.
- That comment lists the human check for the owner: that the owner runs /greet, answers with their name, and judges whether the question and the greeting read as one friendly exchange.
