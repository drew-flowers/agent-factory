# Agent factory

A Claude Code plugin that builds software from GitHub issues. The owner approves each issue's acceptance criteria before any work starts. This file records what the owner wants from the plugin, the decisions made, and the roadmap. The repo builds itself with its own factory.

## How to read this file

- A line marked **(agent)** is the agent's assumption or proposal. The mark covers the whole list item or paragraph it starts. The owner can veto it at any gate.
- A line without the mark is a decision the owner made.
- A line that starts with `?` is a question that nobody has answered yet.

## Terms

- **Owner:** the person who approves the design and reviews each milestone PR.
- **Criterion:** one line in an issue's acceptance criteria. It says what someone can observe when the issue is done.
- **Locked tests:** the acceptance tests for an issue. The builder writes them from the criteria before any code, then tags them in git. After that, nothing may change them except two amendments that the verifier judges.
- **Verifier:** the `/verify-pr` skill. It checks a PR against its issue in a fresh context, then posts a verdict as a PR comment.
- **Check:** `.factory/check.sh`, the project's one verification command.
- **Gate:** `merge-gate.sh`, a script that decides with fixed rules whether a PR can merge.
- **Trunk:** see [The trunk](#the-trunk).

## Intent

The owner's words, unedited:

> Iterative improvement as AI technology and best practices evolve.

> Consider also cases where teams merge to a develop branch before they merge to a main/master branch

> In many cases, these skills are just plug-and-play, but some repos might benefit from keeping the factory informed of standards, best practices, architecture, and any other context

> This is future scope, but I'd like to see capacity for automated jobs that can be run on a set cadence.

The owner passed on a friend's description of a scheduled job:

> so like every 10 issues in a project it'll run "housekeeping" which looks for things it should be reusing, duplication, deviations from patterns, things that *should* be patterns, etc. it now moves stuff from memory into repo docs etc

The owner confirmed that "memory" here means Claude's memory files.

## Decisions

### The trunk

The trunk is the branch that the factory merges work into. The factory cuts milestone branches from the trunk. Milestone PRs target the trunk, and so do PRs for issues that have no milestone. The gate reads `.factory/config` and `.factory/check.sh` from the trunk.

- A `BASE_BRANCH` setting in `.factory/config` on the GitHub default branch names the trunk. The factory reads this one setting from the default branch. It reads every other setting from the trunk.
- (agent) If there is no `BASE_BRANCH` setting, the trunk is the GitHub default branch. A project that uses `main` today keeps working with no change.
- (agent) In a develop flow, the trunk is `develop`. The team releases `develop` to `main`. The factory never merges into `main` in that flow.
- (agent) Each skill finds the trunk's name and uses it, where it uses `main` today.

```mermaid
flowchart RL
  subgraph "No BASE_BRANCH, default branch main"
    i1[issue PR] --> m1[milestone-M] --> t1[main]
  end
  subgraph "No BASE_BRANCH, default branch master"
    i2[issue PR] --> m2[milestone-M] --> t2[master]
  end
  subgraph "BASE_BRANCH=develop"
    i3[issue PR] --> m3[milestone-M] --> t3[develop] -. a person releases .-> r3[main]
  end
```

### Tests of the factory

- Shared test helpers go in `test/lib/`. Examples are a fake `gh` and the setup of a throwaway repo. Any issue can add to them, and the verifier judges a change to them as it judges any code.
- (agent) The gate always runs from the trunk's copy of `merge-gate.sh`, never from the PR under review. Thus a PR can't change the gate that judges it.

### The first issues

Three issues come before milestone 1, with no milestone, in this order:

1. #14: the factory calls GitHub only through its REST API. Claude Code cloud sessions refuse GitHub's GraphQL API, which the gate uses today.
2. #15: the gate merges into the trunk.
3. #16: the skills, the templates and the README name the trunk.

(agent) This repo's default branch is `master`. Until #15 merges, `merge-gate.sh` looks for a branch named `main`, so it can't judge #14 or #15. Each of them follows every other step: locked tests first, then the verifier. Then the owner merges the PR. The gate judges #16. Because `AUTO_MERGE` is off, the gate then gives #16 to the owner to merge.

### Standards and context

(agent) A repo can tell the factory its standards, its architecture and other context (milestone 4). Each rule that a tool can check goes into the check. Builders read the other rules from the repo's docs. The verifier still judges correctness only. Housekeeping (milestone 5) reports where the code drifts from the rules.

### Scheduled jobs

(agent) A scheduled job observes, measures and proposes. It never changes what the owner approved. Its output goes through a door that already exists:

- a bug filed with `/bug`,
- a request under `## For /shape` in a PR body, which `/run-milestone` copies into the milestone PR,
- a notification.

## Roadmap

The owner placed scheduled jobs in milestone 5. (agent) The grouping and order of milestones 1 to 4 is the agent's proposal.

1. **The factory tests itself**: done when each way around the gate has a test. Each test fails if someone removes its rule from the gate. The scripts pass in CI on Linux and on macOS.
   Scope: a fake `gh` and throwaway-repo helpers. Tests for `merge-gate.sh`, `lock-tests.sh` and the test-lock hook. CI on Linux and macOS. Fixes for `tac` and `source <(...)` on macOS. `lock-tests.sh` stops adding a commit trailer that names a model.
   Not: CI on Windows. (agent)
2. **No unproven pass**: done when the gate refuses a PR unless every locked test ran and passed. The gate counts a verdict only from the verifier.
   Scope: a results file that the check writes and the gate reads. A way for the gate to tell the verifier's verdict from a verdict that anyone else posted.
3. **The factory learns**: done when the owner sees in one place what needs them. The owner sends work back from a milestone review as a bug or a `/shape` request. The cause of each one reaches `/shape` and the check.
   Scope: `/status`. `/retro`, which sorts each returned item by its cause. It also counts rounds, escalations and failed verdicts from the GitHub comments.
4. **Easy to adopt**: done when a new user can see a worked example. A repo can tell the factory its standards, architecture and other context. A project can find out that its installed factory files are out of date.
   Scope: repo onboarding, `check.sh` recipes for common stacks, an example project, a CHANGELOG, and `setup.sh --check`.
5. **Runs on a schedule**: done when jobs run on a set cadence or every N issues in a repo. They stay within a time and cost limit. They report only through the doors in [Scheduled jobs](#scheduled-jobs).
   Scope: the time and cost limit first. Then these jobs (agent):
   - **Resume:** start `/run-milestone` again after the owner answers an escalation.
   - **Digest:** send `/status` to the owner every day.
   - **Trunk health:** run the check on the trunk when nothing changed, to find drift and flaky tests.
   - **Upstream watch:** read changes in Claude Code, in models and in the `ste` upstream, and propose changes.
   - **Benchmark:** run the factory on the example project with each model, and record the pass rate, rounds and cost.
   - **Verifier audit:** run the verifier again on a sample of merged PRs, with a different model, and record how often a pass was wrong.
   - **Mutation testing:** put small bugs into the trunk's code, and record which ones no test catches.
   - **Hygiene:** remind the owner of old escalations, and remove stale branches, worktrees and tags.
   - **Housekeeping:** every N issues, find duplication, missed reuse and drift from the repo's patterns. Propose moving rules from Claude's memory files into the repo's docs.

   ? Is N a setting, or 10 as in the friend's description? Is the cost limit per job or for all jobs together? Which notification channel? These are for when milestone 5 is detailed.

### Later

These items have no milestone and no order.

- Run the verifier on a different model from the builder.
- (agent) The factory has no idea of test helpers that several issues share, in the projects it builds. The first issue that puts a helper in the locked test folder owns it, and the gate stops every later issue from changing it.
- (agent) `/shape` keeps its draft uncommitted. That fails in a temporary container, or with a hook that requires a clean working tree.
- (agent) `setup.sh` starts a new `CLAUDE.md` with a blank line.
