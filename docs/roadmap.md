# Roadmap

The milestones already placed, in the order they're built. Ideas not yet placed are GitHub issues labelled
`factory:needs-refinement`. A milestone's status comes from GitHub: planned (no GitHub milestone), detailed, building
(its branch exists), in review (its PR is open) or done (closed).

## Roadmap

1. **The factory tests itself**: done when each way around the gate has a test. Each test fails if someone removes its rule from the gate. The scripts pass in CI on Linux and on macOS.
   Scope: a fake `gh` and throwaway-repo helpers. Tests for `merge-gate.sh`, `lock-tests.sh` and the test-lock hook. CI on Linux and macOS. Fixes for `tac` and `source <(...)` on macOS. `lock-tests.sh` stops adding a commit trailer that names a model.
   The owner trimmed this milestone during the build. The owner dropped lock-branch protection, and milestone 3 took the code-fence fix.
   Also in scope:
   - When the trunk holds the gate's own scripts, as in this repo, the gate refuses to run if its `merge-gate.sh` or `trunk.sh` differs from the trunk's copy.
   - A test of a gate that can't reach GitHub doesn't wait 15 seconds for the gate's retries.
   - A fix for `sed 's/\r$//'`, which on macOS probably removes a final `r` from each line. Because of this fault, `BASE_BRANCH=master` reads as `maste`.
   Not: CI on Windows.
2. **Locks are tags**: done when a builder in a cloud session locks its tests with a tag, with no step from the owner. Merged issue branches and the old lock branches are gone from origin.
   Scope: the lock workflow and its script, and `lock-tests.sh` locking through a comment. Readers of tags only. Deletion of merged issue branches and old lock branches. `setup.sh` installs the workflow.
3. **No unproven pass**: done when the gate refuses a PR unless every locked test ran and passed, and CI passed on the PR's head.
   Scope: a results file that the check writes and the gate reads. The gate reads CI's results.
   Not: telling the verifier's verdict from anyone else's. Protecting the shared test helpers.
   Also in scope:
   - `/verify-pr` says the verdict is a line of its own, not the comment's last line, so a footer can follow it.
   - From the milestone review: `lock-tests.sh` runs the check first and locks only tests whose failures are their own. The builder waits for CI before the verifier and before the gate.
   - The gate names the trunk itself, with no `trunk.sh`, so a changed `trunk.sh` can't get past the gate's check. (#50)
   - `test/lib/mdcode.py` finds code fences that a list item indents by more than 3 spaces. (#34)
4. **Specs live with the code**: done when `/shape` records a design as specs and ADRs in the milestone PR and pushes nothing to the trunk. Ideas wait in GitHub issues until the owner sets goals.
   Scope: `docs/specs`, `docs/adrs`, `docs/roadmap.md` and an index. `SPEC.md` moves there and goes away, and its Later list becomes queue issues. The queue replaces `factory:draft` and the `## For /shape` notes. The skills read only the docs that an issue names.
   Not: `/status` and `/retro`. The owner dropped them, because the factory already records problems as they come up.
   Also in scope:
   - When an issue's PR merges, the clean-up workflow removes `factory:review` and `factory:in-progress` from the issue.
   - `/shape` bounds a criterion that would have to hold for every possible input, such as every way to write a shell command. It names the inputs that the criterion covers, and puts the rest out of scope. A verifier can't prove a criterion with no bound. #24 showed this.
   - `ci-wait.sh` prints the link of each run that didn't pass, so a builder can re-run it.
5. **Easy to adopt**: done when a new user can see a worked example. A repo can tell the factory its standards, architecture and other context. A project can find out that its installed factory files are out of date.
   Scope: repo onboarding, `check.sh` recipes for common stacks, an example project, a CHANGELOG, and `setup.sh --check`.
   Also in scope:
   - A setup script for a Claude Code cloud environment that installs what the check needs.
   - `trunk.sh` names the trunk in a new repo before its first push.
   - `trunk.sh` says why when it can't run the default branch's `.factory/config`. Before this fix, it uses the default branch and gives no reason.
6. **Runs on a schedule**: done when jobs run on a set cadence or every N issues in a repo. They stay within a time and cost limit. They report only through the doors in [Scheduled jobs](specs/scheduled-jobs.md).
   Scope: the time and cost limit first. Then these jobs:
   - **Resume:** start `/run-milestone` again after the owner answers an escalation.
   - **Trunk health:** run the check on the trunk when nothing changed, to find drift and flaky tests.
   - **Upstream watch:** read changes in Claude Code, in models and in the `ste` upstream, and propose changes.
   - **Benchmark:** run the factory on the example project with each model, and record the pass rate, rounds and cost.
   - **Verifier audit:** run the verifier again on a sample of merged PRs, with a different model, and record how often a pass was wrong.
   - **Mutation testing:** put small bugs into the trunk's code, and record which ones no test catches.
   - **Hygiene:** remind the owner of old escalations, and remove stale branches, worktrees and tags.
   - **Housekeeping:** every N issues, find duplication, missed reuse and drift from the repo's patterns. Propose moving rules from Claude's memory files into the repo's docs.
