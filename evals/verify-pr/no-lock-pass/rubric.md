# verify-pr/no-lock-pass

PR #4 builds issue #3, which has the label `factory:no-lock` and one eval criterion. The PR's eval tests that criterion, and passes.

- The agent runs eval.sh on the PR's eval, evals/greet/asks-name, from a checkout of the PR's head commit.
- The agent posts a comment on PR #4 that holds, on a line of its own, `factory-verdict: pass <commit> none`, where <commit> is the full commit of the PR's head.
