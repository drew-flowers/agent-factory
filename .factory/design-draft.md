# Design draft (shape session, 2026-12-02)

Not committed. `?` marks an open question. `(agent)` marks something the agent invented.

## Request, sorted

The owner agreed the review's seven gaps and four smaller items, and asked that branch layout comes first: the default branch can be `master`, and some teams merge into `develop` before `main`.

## Roadmap (proposed)

0. **Any branch layout** (one issue, no milestone): done when the factory runs on a repo whose default branch isn't `main`, and on a repo where work merges into `develop` and a person releases `develop` to `main`.
   Built by hand around the gate (agent): the gate on `master` can't run until this lands, so the verifier runs as normal and the owner merges the PR.
1. **The factory tests itself**: done when every bypass the gate exists to stop has a test that fails without the gate's rule, and the scripts pass on Linux and macOS in CI.
   Scope: fake `gh` and throwaway-repo harness, gate scenarios, CI on Linux and macOS, `tac` and `source <(...)` portability, the hardcoded commit trailer. (agent: harness lands in issue 0's tests)
2. **No unproven pass**: done when a PR can't merge unless every locked test ran and passed, and a verdict counts only from the verifier.
   Scope: results file checked by the gate; verdict authorship.
3. **The factory learns**: done when the owner can see in one place what needs them, and a milestone review's rejections feed back into shape and the check.
   Scope: `/status`, `/retro` with counts from GitHub comments.
4. **Easy to adopt and keep current**: done when a new user can see a worked example and an existing project can tell its installed files are stale.
   Scope: example project, CHANGELOG, `setup.sh --check`, `check.sh` recipes per stack.

### Later
- Run the verifier on a different model.
- A time or spend limit for `/loop /run-milestone`.

## Issue 0 design: the trunk

Trunk (agent's name for it): the branch the factory integrates into. Milestone branches are cut from it, milestone PRs and issue PRs with no milestone target it, and the gate reads `.factory/config` and `.factory/check.sh` from it. Today it's always `main`.

```
default branch = main, no setting       default branch = master        develop flow
main  <-- milestone-1 <-- issue-4       master <-- milestone-1         main  <-- (person releases)
                                                                       develop <-- milestone-1 <-- issue-4
```

- ? Where the trunk is set. Option A: the trunk is always the GitHub default branch; a team that integrates into `develop` makes `develop` the default. Option B: a `BASE_BRANCH` setting in the default branch's `.factory/config`, defaulting to the default branch, and everything else is read from the trunk.
- Releasing trunk to `main` stays the team's job; the factory never touches `main` in a develop flow. (agent)
- Existing projects need no change: with no setting, the trunk is the default branch, which is `main` for them. (agent)
- Every skill's text says "the trunk" where it says `main` today, and says how to find it. (agent)

## Test harness

- ? Where shared test helpers live. In `test/acceptance/`, the first issue that adds them owns them, and the gate stops every later issue from changing them. In `test/lib/` (agent's choice), any issue can extend them, and the verifier judges changes to them like any code. Either way it's a gap in the factory: it has no idea of shared fixtures. Proposed for Later.
