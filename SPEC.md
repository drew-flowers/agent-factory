# Agent factory

A Claude Code plugin that builds software from GitHub issues. The owner approves each issue's acceptance criteria before any work starts. This file records what the owner wants from the plugin, the decisions made, and the roadmap. The repo builds itself with its own factory.

## How to read this file

- A line marked **(agent)** is the agent's assumption or proposal. The mark covers the whole list item or paragraph it starts. The owner can veto it at any gate.
- A line without the mark is a decision the owner made.
- A line that starts with `?` is a question that nobody has answered yet.

## Terms

- **Owner:** the person who approves the design and reviews each milestone PR.
- **Criterion:** one line in an issue's acceptance criteria. It says what someone can observe when the issue is done.
- **Locked tests:** the acceptance tests for an issue. The builder writes them from the criteria before any code, then locks them with a tag in git, which a GitHub Action creates. After that, nothing may change them except two amendments that the verifier judges.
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

The owner said that "memory" here means Claude's memory files.

> I am often kicking off sessions from my phone, and would like this to be seamless.

> I should be able to run the whole workflow, given an environment capable of supporting it.

On locking tests, after lock branches turned out to need their own protection:

> The solutions thus far seem like workarounds, so I don't want to invest too heavily into getting them to work, when tags seem like the right solution for the job.

> The only thing I'm worried about is making the correct workflow unnecessarily difficult for the purposes of making the incorrect one impossible.

On protecting the shared test helpers in `test/lib/` from a PR:

> That hole does not seem worth pursuing. Similar feeling as to when we tried to limit git command usage.

On CI that is still running when the builder reaches the gate:

> When CI is running, watching until merge is good.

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

### Cloud sessions

The owner wants to start every step of the factory from the phone, in Claude Code cloud sessions. That includes `/shape`, `/run-milestone`, answers to escalations, the milestone review and merges.

These facts about cloud sessions come from the Claude Code docs:

- GitHub's proxy rejects tag pushes and branch deletions. It accepts a push to any branch. (agent) It also refuses writes to refs through the GitHub API, as seen in this repo's sessions.
- REST calls through `gh api` work. GraphQL calls get a 403 error.
- A session starts from a fresh clone. A cloud environment doesn't include shellcheck. A setup script for the environment can install it.

So a GitHub Action creates the test lock's tags, and `/shape` keeps its draft in a GitHub issue. The next two sections describe them.

### The test lock

The owner decided:

- A lock is a tag: `acceptance/<N>` for the first lock, and `acceptance/<N>.<k>` for each amendment.
- A GitHub Action creates the tags, because a cloud session can't push them. `lock-tests.sh` pushes the issue branch and posts a comment `factory-lock: <commit>` on the issue. For an amendment, the comment also holds the reason.
- The workflow runs on issue comments, so GitHub runs the default branch's copy, and a builder's branch can't change it.
- A check belongs in the workflow only if nothing later catches the same mistake. The workflow checks three things: the comment's author has write access, the commit exists on origin, and the tag doesn't exist yet. It never moves a tag. The gate catches the rest: a lock that adds no tests, a third amendment, a test changed after locking.
- Only a refusal stops the builder. If the workflow refuses, it replies on the issue with the reason, and `lock-tests.sh` exits 1 and prints it. If no tag appears within 3 minutes and no reply either, `lock-tests.sh` warns and carries on. The gate refuses the PR later if the tag never appears.
- A tag that the owner creates by hand counts as a lock. That's the way round a broken workflow.
- No ruleset protects the tags. A normal push never moves a tag, and the workflow never moves one. Someone with push rights can still move a tag by hand.
- When a PR from an `issue-<N>-...` branch merges, the workflow deletes that branch. The lock branches that milestone 1 left on origin get deleted once.
- The gate, the test-lock hook and `/verify-pr` read only tags. The code for lock branches comes out.
- The test-lock hook gives early feedback only. It stops the builder from editing a locked test file, with a tool or with a shell command such as `rm` or `git checkout`. It doesn't read commands that change tags.
- Decided against: a hook that reads `git` commands to protect the locks. A hook that reads command text can't see every way to write a command. #24 tried this, and its PR failed verification five times.
- Decided against: lock branches with a ruleset. They needed admin setup and their own protection, and cloud sessions couldn't delete them.
- Decided against: a lock that lives only in a comment. The owner chose real tags.

(agent):

- `lock-tests.sh` always locks through a comment, even on the owner's own computer, so there is one way to lock.
- The workflow's checks live in a script that the workflow runs, so tests can run it with the fake `gh`.
- `setup.sh` installs the workflow in a project, with the other factory files.
- The workflow run that deletes a merged branch also deletes any `acceptance/*` branch whose issue is closed. That covers the one-time clean-up.
- The repo is public, so Actions cost nothing. On a private repo, each lock uses about one minute of the plan's Actions allowance.

### Proving a pass

The owner decided:

- The gate refuses a PR unless every locked test ran and passed. The check reports each test's result to the gate, so a check that skips a test, or runs none, can't pass a PR.
- The gate refuses a PR whose CI failed on its head commit, and waits while CI is still running. The gate's own check runs on one system only, and CI also runs on macOS.
- Decided against: telling the verifier's verdict from one that someone else posted. The builder and the verifier post as the same GitHub user. Real separation would need the verifier to run somewhere else, such as GitHub Actions. The gate trusts any verdict, and the check's results prove the tests.
- Decided against: protecting the shared test helpers in `test/lib/`. A PR can change a helper that locked tests call.

(agent):

- The gate passes the check a file path in `FACTORY_RESULTS`, outside the checkout, so a file committed in the PR can't stand in for the results. The check writes one line per test file, `pass <path>` or `fail <path>`, with the path relative to the checkout root. A file passes only if every test in it ran and passed. A `fail` line beats a `pass` line for the same file.
- If the check writes no results, the gate refuses. A project adopts the rule by changing its `check.sh`. `setup.sh`'s template shows how.
- `ACCEPTANCE_TESTS` in `.factory/config` is a regex for which locked files are tests, so fixtures and data files need no result. By default, every locked file is a test.
- `lock-tests.sh` runs the check before it locks, and refuses while anything fails but the tests it's about to lock. A step of the check that isn't a test, such as shellcheck, writes `fail <step>` when it fails, so `lock-tests.sh` sees it. The gate ignores those lines.
- The builder waits for CI before asking the verifier, and fixes a CI failure first. A new script, `ci-wait.sh`, waits while CI runs on the PR's head, then says which runs didn't pass. When GitHub cancels a run that never started, the builder runs it again once.
- The gate itself never waits. When it says "CI still running", the builder waits with `ci-wait.sh` and runs the gate again.
- The gate reads the check runs on the head commit. A run that failed, ended as cancelled or timed out makes the gate refuse. A run that's still queued or in progress makes it refuse with "CI still running". A repo with no CI passes this rule.

### Specs, decisions and the queue

- The factory never pushes to the trunk. `/shape` commits its changes to the docs to the milestone branch, and cuts that branch from the trunk if it doesn't exist yet. The owner reviews the docs with the code in the milestone PR.
- `docs/specs/<area>.md` says what one area of the product does, as it will be once the milestone merges. It has three sections: Intent, Behaviour and Out of scope. A change edits the spec in place.
- A spec's Intent says what must be true and what would feel wrong, in words the owner approved at gate 1. It quotes nobody, because a quote isn't a distillation of the intent.
- `docs/adrs/NNNN-<slug>.md` records one decision: its context, the decision, the options rejected and the consequences. After it merges, only its status changes, such as "Superseded by 0012".
- `docs/README.md` is an index, with one line for each spec and ADR, and the terms. `/shape`, the builder and the verifier read the index, then only the files the work needs, so nobody has to read a large repo's docs whole.
- The folders are settings in `.factory/config`, with `docs/specs` and `docs/adrs` by default, so a repo with its own ADR folder keeps it.
- `docs/roadmap.md` holds the milestones already placed, in order. The owner chose a file over GitHub milestones.
- **The queue:** an idea, a roadmap change, or a problem noticed during a build or a scheduled job, is an issue labelled `factory:needs-refinement`. Builders don't take it. The owner can file one from the GitHub app. The queue replaces the `factory:draft` label and the `## For /shape` notes in milestone PRs.
- `/shape` works on the queue issues that the request names, and asks if it names none. A design in progress is the body of its queue issue, so a later session can continue it. When `/shape` records the design, it closes the issue.
- No session asks the owner whether to add to the roadmap or the queue, or offers to take items from it. Placing ideas is for when the owner sets goals. An agent files a problem it notices as a queue issue without asking.
- Each issue names the specs and ADRs it builds on, in a `## Docs` section. The builder and the verifier read those. The verifier reads them from the milestone branch, so a PR can't change the spec that judges it.
- Builders don't change the docs. The gate flags a PR that touches them.
- The "(agent)" marks stay in the queue issue while the design is open. The docs hold only what the owner approved.

### The first issues

These issues came before milestone 1, with no milestone:

1. #14: the factory calls GitHub only through its REST API.
2. #15: the gate merges into the trunk.
3. #16: the skills, the templates and the README name the trunk.
4. #20: the gate runs the check without the Git Bash settings (`MSYS_NO_PATHCONV`, `MSYS2_ARG_CONV_EXCL`) that the gate sets for its own `git` calls. The gate found this fault when it judged #16.

The owner merged each PR.

More issues come next, also before milestone 1 and with no milestone. Each issue merges into `master` on its own, as #14 to #16 did.

- #23 moved the test lock from tags to branches. The owner merged it.
- #24 stopped without a merge. It made the hook read lock branches, and also read `git` commands. Milestone 1 has the issue that replaces it.
- #25 keeps `/shape`'s draft in a GitHub issue. It comes next.

### Standards and context

(agent) A repo can tell the factory its standards, its architecture and other context (milestone 5). Each rule that a tool can check goes into the check. Builders read the other rules from the repo's docs. The verifier still judges correctness only. Housekeeping (milestone 6) reports where the code drifts from the rules.

### Scheduled jobs

(agent) A scheduled job observes, measures and proposes. It never changes what the owner approved. Its output goes through a door that already exists:

- a bug filed with `/bug`,
- an issue in the queue (`factory:needs-refinement`),
- a notification.

## Roadmap

The owner placed scheduled jobs in milestone 6 and test locking in milestone 2. (agent) The grouping and order of the other milestones is the agent's proposal.

1. **The factory tests itself**: done when each way around the gate has a test. Each test fails if someone removes its rule from the gate. The scripts pass in CI on Linux and on macOS.
   Scope: a fake `gh` and throwaway-repo helpers. Tests for `merge-gate.sh`, `lock-tests.sh` and the test-lock hook. CI on Linux and macOS. Fixes for `tac` and `source <(...)` on macOS. `lock-tests.sh` stops adding a commit trailer that names a model.
   The owner trimmed this milestone during the build. The owner dropped lock-branch protection, and milestone 3 took the code-fence fix.
   Also in scope (agent):
   - When the trunk holds the gate's own scripts, as in this repo, the gate refuses to run if its `merge-gate.sh` or `trunk.sh` differs from the trunk's copy.
   - A test of a gate that can't reach GitHub doesn't wait 15 seconds for the gate's retries.
   - A fix for `sed 's/\r$//'`, which on macOS probably deletes a final `r` from each line. Because of this fault, `BASE_BRANCH=master` reads as `maste`.
   Not: CI on Windows. (agent)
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
   Also in scope (agent):
   - A setup script for a Claude Code cloud environment that installs what the check needs.
   - `trunk.sh` names the trunk in a new repo before its first push.
   - `trunk.sh` says why when it can't run the default branch's `.factory/config`. Before this fix, it uses the default branch and gives no reason.
6. **Runs on a schedule**: done when jobs run on a set cadence or every N issues in a repo. They stay within a time and cost limit. They report only through the doors in [Scheduled jobs](#scheduled-jobs).
   Scope: the time and cost limit first. Then these jobs (agent):
   - **Resume:** start `/run-milestone` again after the owner answers an escalation.
   - **Trunk health:** run the check on the trunk when nothing changed, to find drift and flaky tests.
   - **Upstream watch:** read changes in Claude Code, in models and in the `ste` upstream, and propose changes.
   - **Benchmark:** run the factory on the example project with each model, and record the pass rate, rounds and cost.
   - **Verifier audit:** run the verifier again on a sample of merged PRs, with a different model, and record how often a pass was wrong.
   - **Mutation testing:** put small bugs into the trunk's code, and record which ones no test catches.
   - **Hygiene:** remind the owner of old escalations, and delete stale branches, worktrees and tags.
   - **Housekeeping:** every N issues, find duplication, missed reuse and drift from the repo's patterns. Propose moving rules from Claude's memory files into the repo's docs.

   ? Is N a setting, or 10 as in the friend's description? Is the cost limit per job or for all jobs together? Which notification channel? These are for when milestone 6 is detailed.

### Later

These items have no milestone and no order.

- Run the verifier on a different model from the builder.
- (agent) The factory has no idea of test helpers that several issues share, in the projects it builds. The first issue that puts a helper in the locked test folder owns it, and the gate stops every later issue from changing it.
- (agent) `setup.sh` starts a new `CLAUDE.md` with a blank line.
