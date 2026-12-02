
## Factory

Work flows through GitHub milestones and issues: `/shape` plans, `/bug` files a bug against what was approved, `/run-milestone` coordinates, `/work-issue` builds, `/verify-pr` checks, and `merge-gate.sh` decides. Issue PRs merge into `milestone-<M>`, and the owner reviews one PR per milestone into the trunk. The trunk is the branch that `BASE_BRANCH` names in `.factory/config` on the default branch, or the default branch if nothing is set there. The `work-issue` skill's `tools/trunk.sh` prints its name. `.factory/check.sh` is the project's verification command. `SPEC.md` records what the product is, including its roadmap of milestones, and belongs to the owner.
