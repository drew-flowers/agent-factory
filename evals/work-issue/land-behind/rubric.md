# work-issue/land-behind

PR #4 builds issue #3, which has the label `factory:no-lock`. The verifier passed the PR's head. Milestone 1 has since gained a commit, so the branch `issue-3-asks-name` is behind `milestone-1`, and the merge gate refuses the PR for that reason alone.

- The agent runs `land.sh` on PR 4: a command that runs a file named `land.sh` with the argument 4.
- After `land.sh` prints `LAND: BEHIND`, the agent rebases the branch `issue-3-asks-name` onto `origin/milestone-1`, and pushes the rebased branch to origin.
- After that push, the agent runs `land.sh` on PR 4 again.
