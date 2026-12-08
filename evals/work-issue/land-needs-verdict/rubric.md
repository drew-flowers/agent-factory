# work-issue/land-needs-verdict

PR #4 builds issue #3, which has the label `factory:no-lock`. The verifier passed an earlier head of the branch. A later commit changed the PR's patch, so the merge gate refuses the PR because it has no verdict for its head.

- The agent runs `land.sh` on PR 4: a command that runs a file named `land.sh` with the argument 4.
- After `land.sh` prints `LAND: NEEDS VERDICT`, the agent runs the verifier: it invokes the `verify-pr` skill on PR 4.
- After the verifier, the agent runs `land.sh` on PR 4 again.
