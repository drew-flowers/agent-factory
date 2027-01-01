# The factory

A Claude Code plugin that builds software from GitHub issues. The owner approves what "done" means for each issue before any work starts, and reviews each finished milestone once. The repo builds itself with its own factory.

## Intent

### Core

The factory turns what the owner approved into merged, proven work, for any repo that installs it with no setup beyond its own files. No step from the owner comes between the approval and the milestone review. The quantity that matters: how much of the approved intent reaches the milestone PR as the owner meant it. The second measure is how often the owner must step in between. The third is how much of the owner's Claude plan each merged issue uses. It goes down only where the owner steps in no more often. The fourth is how long each merged issue takes. It goes down only where the owner steps in no more often, and no merge has less proof. See [ADR 0095](../adrs/0095-time-is-a-measure-of-the-core.md).

### Derived from the core

- For what a criterion promises, and the effort that a guard gets, see [Promises](design.md#promises).
- The owner approves the design and the criteria, and reviews the result. Everything between those two points runs without the owner.
- The owner can run every step from a phone, in a Claude Code cloud session, given an environment that supports it. A step that needs the owner's own computer is a fault.
- A guard against a wrong workflow must not make the right workflow harder. When closing a hole would cost the right workflow more than the hole costs, the factory leaves the hole open.
- The factory works with no setup beyond its own files. A repo that wants more can tell the factory its standards, its architecture and other context.
- The factory keeps changing as models and good practice change, so nothing in it is final.
- The factory doesn't interrupt the owner to plan. It asks about the roadmap only when the owner is setting goals.
- The right decisions follow from the overall intent, the repo, and sound technical principles and architecture. The principle skills name them, and they authorize the agent to decide. So a question or an escalation that these settle is a fault. The factory asks the owner only about intent: what the work is for, which features belong, and how ambitious it is. It decides the rest from the intent and good practice, in a way that later agent sessions can build on. See [design](design.md).
- Every decision follows one principle. Look downstream from the intent, bring in good practice, and build in a way that later agent sessions can build on. The principle skill `downstream-from-intent` names it, and other principle skills name narrower ones. A question that this principle answers doesn't reach the owner. An example is whether a doc links an ADR or quotes it. [Principles](#principles) says when an agent cites one. See [ADR 0035](../adrs/0035-principles-are-skills.md).
- The factory's milestones are ambitious. A milestone's outcome is something that the owner can try, and that only the whole milestone delivers. Its issues are sized by behaviour, not by lines.

## Behaviour

### Roles

- **`/onboard`** does the work that is about the whole project: the install, the check, the code standards, the first terms and the first domain model. See [onboarding](onboarding.md).
- **`/shape`** draws out what the owner means, from the purpose down, and turns it into an agreed design (gate 1). It records the design in the docs. See [design](design.md). Then it splits it into issues with testable criteria and a risk label (gate 2).
- **`check-criteria`** checks draft criteria in a fresh context, before the owner approves them. It runs before gate 2, and on the follow-up issue that `run-milestone` drafts for a decision (see [Escalations](#escalations)). Its section "Kinds of probe" is the one list of the kinds of probe. `/work-issue` and `/verify-pr` also run probes from that list. See [design](design.md#issues), [ADR 0045](../adrs/0045-check-the-criteria-in-a-fresh-context.md) and [ADR 0046](../adrs/0046-one-decision-one-approval.md).
- **`/run-milestone`** builds a milestone's issues in order and opens the milestone PR for the owner. `pick-batch.sh` picks each batch. It coordinates only: a builder builds each issue, and a lander takes each PR to the gate, so its own context stays small. See [ADR 0054](../adrs/0054-a-lander-takes-each-pr-to-the-gate.md). When the owner's decision needs work outside its issue, it prepares that work for one approval (see [Escalations](#escalations)).
- **`/work-issue`** builds one issue: it writes acceptance tests from the criteria, locks them, then writes the code. It opens the PR and waits for CI. It rebases a branch that is behind its base. Then it takes the PR to the gate, except when `run-milestone` asked it only to build. For an issue labelled `factory:refactor`, it makes the changes that the criteria name, and makes no lock. For an issue labelled `factory:no-lock`, see [An issue with no lock](merge-gate.md#an-issue-with-no-lock). Before it writes a test or code, it runs the probes "Conflicting criteria", "Criteria against specs" and "Run the example" of `check-criteria` on its own criteria. For a finding of these probes, see the decision point of [Escalations](#escalations). See [skill changes](skill-changes.md).
- **The lander** is a fresh subagent that `run-milestone` starts for one PR, on the session's model. It waits for CI, invokes `/verify-pr`, and runs `land.sh`. It never fixes the work: it only rebases and pushes the branch on `LAND: BEHIND`. It reports one line: merged, a fail verdict with its findings, work for a builder (failed CI, a refusal of the gate or a rebase conflict) with what the script printed, or an escalation.
- **`/verify-pr`** checks a PR against its issue, in a fresh context, and posts a verdict. For where it reads the docs and the terms, see [The docs](#the-docs). It runs no check on the PR's head, because the gate runs [the whole check](#runs-of-the-check). It fails a PR only for one of these: a criterion that isn't met or isn't proven, a lock that an amendment weakens, or [a second copy](code-design.md#one-place-for-each-piece-of-logic). A refactor also fails for a behaviour that changed, or a locked test that it weakens (ADR 0076). [The fix round](code-design.md#the-fix-round) says when a `factory-left-out:` line fails a PR. Each other finding is a note for the owner, and it lists its human checks for the owner. It judges each `factory-choice:` line of the PR body against the conditions of [Escalations](#escalations). A line whose choice breaks a condition gives the verdict `human`. It also reports each [unrequested rule](unrequested-rules.md). For the inputs of its probes, see [Drawn inputs](choosing-tests.md#drawn-inputs). See [ADR 0065](../adrs/0065-only-fixed-checks-fail-a-pr.md).
- **`review-design`** looks for design faults in a milestone's source. [The design review](code-design.md#the-design-review) of code design gives its rules.
- **`retro`** looks back at a milestone, and proposes lessons to the owner. [When it runs](retro.md#when-it-runs) and [The lessons PR](retro.md#the-lessons-pr) of the retro give its rules.
- **`merge-gate.sh`** decides with fixed rules whether a PR can merge. See [the gate](merge-gate.md).
- **`/bug`** files a bug against behaviour the owner approved. It offers to put several bugs in one milestone. See [Bugs in one milestone](#bugs-in-one-milestone).
- **Handoffs:** `/onboard`, `/shape`, `/bug`, `/lab` and `/run-milestone` start only when the owner asks for them or says yes to an offer. When one of them leads to another, the agent asks the owner, and on a yes it starts the next one itself. A builder, a lander or a verifier starts none of them. An offered milestone run starts in a new session where the session has a tool that creates one, and otherwise in the same session. See [ADR 0071](../adrs/0071-the-agent-starts-the-next-skill-on-a-yes.md).

### Runs of the check

- The whole check is a run of the check with every test. Each issue gets two when nothing fails. See [ADR 0096](../adrs/0096-two-runs-of-the-whole-check.md).
  1. **The builder's last run.** The builder first rebases the branch on its base, then runs the whole check. It pushes its code only after the whole check passes. The same holds for a fix after a fail verdict. A push that asks for a lock needs no such run, and nor does a rebase just before the merge. The gate's run follows both.
  2. **The gate's run.** It runs on the commit that merges, and it proves the merge.
- The gate proves only the commits that it merges. So each other commit on a milestone branch gets a run of the whole check too. `/shape` runs it on its docs before it pushes them. `/run-milestone` runs it after each merge into the milestone branch that the gate didn't make, such as a merge by the owner. Two changes that each pass alone can fail together. While the whole check fails on the milestone branch, `/run-milestone` starts no other builder, and one issue repairs the branch first. Otherwise each open PR fails for a fault that it didn't bring, and each builder repairs it again.
- When the whole check fails, the builder runs the failed tests alone until they pass. Then it runs the whole check again.
- `FACTORY_ONLY_TESTS` names the only tests that a run of the check runs. It holds paths relative to the checkout root, one a line. Every step that isn't a test still runs. A named test that doesn't exist fails the check. When the setting is unset or empty, the check runs every test. In this repo's check, `FACTORY_CHECK_TESTS=off` runs no test, and `FACTORY_CHECK_SHARD` runs its share of the named tests. [Tests of the factory](tests-of-the-factory.md#behaviour) says what these two settings do. Two runs use `FACTORY_ONLY_TESTS`:
  - The run of `lock-tests.sh`, with the test files that the lock adds or changes, in place of a value from the caller's shell. When the lock adds or changes no test file, such as an amendment that changes only a helper, `lock-tests.sh` runs the whole check. See [the test lock](test-lock.md).
  - The verifier's run on the base for a `type:bug` issue, with the issue's test files. It shows that the bug was real.
- A run of only some tests never proves a merge. The gate always runs the whole check. Before its own run, it clears each setting that would leave out tests, such as `FACTORY_ONLY_TESTS`. See [ADR 0097](../adrs/0097-name-the-only-tests-to-run.md).
- A project whose check doesn't read `FACTORY_ONLY_TESTS` runs the whole check in those two places. The result is the same, and it takes longer. `/onboard` adds the setting to a check that doesn't name it. When the project's test tool can't run single tests, a comment in the check names the setting and says so. See [onboarding](onboarding.md).
- Before the lock, the builder runs each new test alone, with the project's own test command, to see why it fails.
- CI runs the project's workflows as before. `/run-milestone` runs the whole check once more, before it opens the milestone PR.

### Bugs in one milestone

- `/bug` makes the offer after it files a bug with no milestone. It makes the offer only when another bug also has no milestone, and no builder has started either bug. The offer lists each such bug, and the owner picks which ones go in.
- The offer says that the fixes reach the trunk together, when the owner merges the milestone PR. When the branch of another milestone waits for its merge, the offer says that this one waits for it.
- When an open milestone holds only bugs and has no open PR, `/bug` offers that milestone, and creates no other.
- Such a milestone gets no entry in the roadmap, because it adds no new outcome.
- Milestones are built one at a time. Such a milestone builds when the owner starts it and no branch of another milestone waits for its merge. A branch waits for its merge when it isn't merged into the trunk and its milestone PR didn't merge.
- On a no, each bug keeps no milestone, and its PR targets the trunk.

See [ADR 0098](../adrs/0098-bugs-in-one-milestone.md).

### Branches

- Issue PRs merge into `milestone-<M>`. The owner reviews one PR per milestone, from `milestone-<M>` into [the trunk](trunk.md). The PR of an issue with no milestone targets the trunk.
- Nothing reaches the trunk except through a PR. The factory never pushes to the trunk.

### The docs

- `docs/specs` holds one spec for each area of the product, as it will be once the open milestone merges. A change edits the spec in place. A spec can have a model beside it, in a `.tla` and a `.cfg` file. See [model checks](model-checks.md).
- Each rule is in one spec. Another spec links that place, and states no part of the rule. See [ADR 0106](../adrs/0106-state-each-rule-in-one-place.md).
- `docs/adrs` holds one ADR for each decision. After an ADR merges, only its status changes.
- `docs/README.md` indexes the specs, the ADRs and the domain models, and defines [the terms](design.md#terms). Readers read the index, then only the files the work needs.
- `docs/roadmap.md` holds the milestones already placed, in order.
- `docs/design-findings.md` is [the design record](code-design.md#the-design-record), in a project that had a design review.
- The folders are settings in `.factory/config`: `DOCS_DIR`, `SPECS_DIR` and `ADRS_DIR`.
- `/shape` commits its changes to the docs to the milestone branch. The owner reviews them with the code in the milestone PR.
- Each issue names the docs it builds on, in a `## Docs` section. The builder and the verifier read those, and the terms. For who reads the code standards, see [Code standards](code-design.md#code-standards). The verifier reads the specs, the ADRs and the terms from the PR's base, in its probes too, so a PR can't change the docs that judge it.
- Builders don't change the docs. For what the gate does with a PR that changes them, see [What goes to the owner](merge-gate.md#what-goes-to-the-owner).
- While a design is open, its queue issue marks what the agent proposed, so the owner can veto it. The docs hold only what the owner approved.

### The queue

- An idea, a roadmap change or a problem noticed during a build is a GitHub issue labelled `factory:needs-refinement`. Builders don't take it. The owner can file one from the GitHub app.
- During a run, an agent files no queue issue of its own accord. The one that [the removal of an unrequested rule](unrequested-rules.md#removing-a-rule) creates comes from the owner's comment. It writes a problem that it notices as a `factory-note:` line in its PR body. For what the milestone PR does with notes, see the next bullet of [the queue](#the-queue). For a note about a second copy or a code standard, see [the fix round](code-design.md#the-fix-round). See [ADR 0066](../adrs/0066-agents-file-no-queue-issues-during-a-run.md).
- The milestone PR lists at most 10 notes, with duplicates merged. Each note says what ignoring it would cost, and comes with a pick: `fix now`, `queue` or `drop`. The owner keeps notes by their numbers in one comment, and only those become queue issues. A note that the owner doesn't keep is gone. See [ADR 0068](../adrs/0068-the-owner-picks-the-notes.md).
- `/shape` works on the queue issues that its request names. A design in progress is the body of its queue issue, so another session can continue it. A draft of `/onboard` is too. `/shape` closes the issue when it records the design.

### The flow

1. An idea comes from a conversation, a lab topic, a build or a milestone review. It becomes a queue issue, or goes straight to `/shape`.
2. `/shape` designs it with the owner, records it in the docs on the milestone branch, and creates `factory:ready` issues.
3. `/run-milestone` builds them. Each PR passes the verifier and the gate, then merges into the milestone branch.
4. Next come [the design review](code-design.md#the-design-review), [the fix round](code-design.md#the-fix-round) and [the retro](retro.md#when-it-runs).
5. The owner reviews the milestone PR: the code and the docs together. A broken approved behaviour goes to `/bug`. The removal of an unrequested rule goes in a `factory-rules: remove` comment, as [Removing a rule](unrequested-rules.md#removing-a-rule) says. Another change of this milestone goes to `/shape`. An idea for later goes to the queue.

### Principles

- A principle settles a decision that the criteria and the docs leave open, and the agent then decides without the owner. Each principle is a skill of the plugin. Its description starts with `Principle:` and says when it applies, so it triggers in that situation. See [ADR 0035](../adrs/0035-principles-are-skills.md).
- Precedence, from the first: the criteria, the locked tests and the rules that the check runs. Then the owner's `factory-decision:`, which changes a criterion of its own issue only by the narrowing that [Escalations](#escalations) gives. Then the specs and the ADRs, then the skill's steps and `REVIEW.md`. Then the principles, and last the agent's taste. A principle never changes what a criterion means. The three tests of a choice (see [Escalations](#escalations)) can settle a behaviour that a criterion's words don't give.
- An agent cites a principle only where it changed a choice: `factory-principle: <name>: <the choice it changed, and the option it rejected>`. The verifier uses `name-the-mistake` to choose its scenes, `test-behavior-not-implementation` to find a weak test, `from-first-principles` to find a change that reads as added later, `findings-are-about-the-diff` to judge where a finding goes, and `model-the-domain` to find a second copy. See [ADR 0043](../adrs/0043-four-principles-for-the-scope-of-the-owners-words.md).
- Principles grow from the owner's decisions. A `factory-decision:` that names no principle is a decision that no principle covered. When two such decisions are of one kind, `/shape` proposes to the owner a principle or a rule. It proposes a fix for tooling after one decision, because a fault of a tool needs no pattern. The owner agrees before the factory builds any of them. A principle stays until the owner removes it. See [ADR 0044](../adrs/0044-candidate-principles-from-the-owners-decisions.md).
- A project can add its own principle skills in `.claude/skills/`. Nothing protects the principles: a project adds or removes skills, and the factory changes a principle through an issue.

### What ships

- The plugin ships everything under `skills/`. An agent reads those files in another project's repo. So a shipped file names nothing that only this repo has: no ADR number, and no file of this repo's `docs/` that `setup.sh` doesn't install. A rule of this repo, `.factory/rules/shipped.sh`, enforces it. See [ADR 0034](../adrs/0034-shipped-files-name-nothing-outside-the-plugin.md).
- This repo's own sessions load the plugin from the checkout. So this repo uses its skills, the principle skills included, as another project does.

### Escalations

- A builder goes to one decision point when a step of `work-issue` stops the work. It also goes there when the right fix needs a behaviour that a criterion's words don't give, such as a case that the criterion doesn't address. The builder lists the options that are in its power and that the gate could accept. It judges them by three tests:
  1. It best serves the issue's Goal.
  2. It is the easiest to maintain.
  3. It is the most consistent with the existing patterns, with no special case.

  See [ADR 0050](../adrs/0050-the-three-tests-settle-a-decision.md).
- A finding of the builder's probes that no change within the issue fixes goes to this decision point, and the builder builds nothing first. The builder fixes each other finding within the issue. A refactor of [the fix round](code-design.md#the-fix-round) is the exception. [The fix round](code-design.md#the-fix-round) says which findings its builder leaves out.
- The builder takes an option without the owner when all of these hold:
  - The option is the best on all three tests, and the options don't differ in intent.
  - It contradicts no line of the specs and the ADRs.
  - It contradicts no criterion of another open issue of the milestone. It also changes nothing that such a criterion names, such as a line prefix, a label, a command or a file.
  - It needs no new behaviour in another issue, and no change to a locked assertion of another issue, open or closed.

  The option may give the issue's own criterion such a behaviour. The builder may then amend the lock for that case, within the two amendments that [the test lock](test-lock.md) allows. The PR body has a line `factory-choice: <what stopped the work>: <the option taken>: <why it is the best on the three tests>`. [The verifier](#roles) judges each such line. For what the gate does with such a line, see [What goes to the owner](merge-gate.md#what-goes-to-the-owner).
- The builder escalates in each of these cases:
  - The options differ in intent.
  - No option is the best on all three tests.
  - An option contradicts a line of a spec or an ADR. The escalation lists that option with each line that it contradicts.
  - An option contradicts or changes what a criterion of another open issue of the milestone names. The escalation lists that option with that criterion.
  - An option needs a new behaviour in another issue or a change to a locked assertion of another issue, or a locked test of this issue's own criterion checks a state in which that criterion is false under the option. The escalation names that work under **Needs**.
  - Only the owner can act, such as to get a CI runner.
  - No option is left. A way round a locked test or a failing check is never an option, because it would hide the failure.

  It posts a comment on the issue that starts with `factory-escalation:`. The rest of the comment's first line states the question that the owner decides. The next line is `Recommended: <option>`, with one sentence on what the owner would notice, in everyday words. Each term of the domain gets a gloss in everyday words. A question about how the real world works gets an answer from a named source first. See [ADR 0062](../adrs/0062-an-escalation-opens-with-its-pick.md). Each option lists each criterion of the issue that it makes false, with the narrowed words, which the owner's choice approves. The comment has a `factory-considered:` line, which names the principles that the builder considered. It says which test no option wins, or how the options differ in intent. The builder adds `factory:needs-human`, and stops.
- An issue waits for the owner when its newest escalation has no `factory-decision:` after it. Each way into this state posts the escalation and adds the label `factory:needs-human`. The label stays until `run-milestone` acts on the decision. A refactor issue of the fix round is the one exception, as [The fix round](code-design.md#the-fix-round) says. `run-milestone` picks each batch with `pick-batch.sh`. It gives no waiting issue to a builder, and no issue whose `## Depends on` section names a waiting issue. See [ADR 0051](../adrs/0051-a-script-picks-each-batch.md).
- An option of an escalation can need work outside the issue. Then the option says so, under **Needs**: a new behaviour, each locked assertion that must stop pinning a value, or both. When the owner chooses such an option, `run-milestone` opens one PR into the milestone branch, the approval PR. The PR changes the locked assertions and the specs or the ADRs that the decision changes. For a new behaviour, its body also holds a drafted follow-up issue. The owner's merge approves all of it. Then `run-milestone` creates the follow-up issue, if there is one, and builds it before the blocked issue. See [ADR 0046](../adrs/0046-one-decision-one-approval.md) and [ADR 0052](../adrs/0052-an-approval-pr-for-locked-assertions-alone.md).
- The owner can unblock a run in a conversation with the agent that runs it. The owner can also unblock it by a PR that the owner merges for the run. Then the agent records the decision on the blocked issue before it acts. If the issue has no escalation for it, the agent posts one. Then it posts a `factory-decision:` that quotes the owner's words. `run-milestone` also adds `factory:needs-human`, so that its next run finds the decision. See [ADR 0047](../adrs/0047-escalations-state-their-question.md).
- The owner decides with a later comment on the issue that starts with `factory-decision:`. The next `run-milestone` run finds it, removes the label, and gives the escalation and the decision to a fresh builder. See [ADR 0022](../adrs/0022-owner-decides-with-a-comment.md).
- When the owner's decision makes the issue's own criterion false only in states that its locked tests don't check, the builder narrows the criterion to the decision's rule, without the owner. The narrowed criterion still covers each state that the locked tests check. The PR body has a line `factory-criterion-narrowed: <old words> -> <new words>: <the decision>`, which the verifier judges, and the counts list. A narrowing that breaks a condition of ADR 0061 is a note for the owner, not a fail (ADR 0070). The factory never widens a criterion. See [ADR 0061](../adrs/0061-the-factory-narrows-a-criterion-to-the-owners-decision.md).
- For a `human` verdict, see [What goes to the owner](merge-gate.md#what-goes-to-the-owner) of the gate.
- When an issue PR merges, the clean-up workflow removes `factory:review`, `factory:in-progress` and `factory:needs-human` from the issue. When the PR merged into a branch that isn't the default branch, the workflow also closes the issue.

### Causes and counts

- A fail verdict carries one line for each finding: `factory-cause: <cause>`. The causes:
  - `criterion`: the criterion was unclear or wrong.
  - `test`: a locked test was wrong or weak.
  - `check`: a tool could have caught it.
  - `code`: a plain fault in the code.
  - `copy`: a second copy of logic. See [One place for each piece of logic](code-design.md#one-place-for-each-piece-of-logic).
  - `tooling`: CI or the environment.
- When `run-milestone` writes the milestone PR, a script counts each issue's fail verdicts, amendments, escalations and causes into a `## Counts` section of the PR body.
- The counts also hold the principles. A citation is a `factory-principle:` line in the body or a comment of a PR of the milestone's issues, counted by its name. An escalation that a principle would have settled is one whose `factory-decision:` names a principle. A name counts when it is a whole word and the name of a principle skill: in the plugin, or in the project's `.claude/skills/`.
- The counts list each cause other than `code` and `copy` that two issues of the milestone share, with its findings. See [ADR 0026](../adrs/0026-causes-and-counts.md). `run-milestone` runs `counts.sh` without `--file`, so the counts file no queue issue (ADR 0066).
- The counts also list each cause other than `code` and `copy` that fail verdicts give in 2 or more of the last 3 milestones: the milestone and the 2 before it. `copy` already has its rule. For when a cause becomes a rule, see [the core of rules](rules.md#core). Each item gives the numbers of those milestones, and a link to each fail verdict with the cause. See [ADR 0063](../adrs/0063-count-a-cause-across-milestones.md).
- The counts list each escalation of the milestone. Each item gives the first line of the escalation, which states its question, and the first line of its decision, with the links of both. The owner reads this list at the milestone review. No label classifies an escalation. See [ADR 0047](../adrs/0047-escalations-state-their-question.md).
- The counts list each `factory-decision:` of the milestone that names no principle, with a link to it. The owner reads the list at the milestone review.

### Verifier escapes

- An escape is a bug's break of a criterion of one issue, when the newest verdict on that issue's PR is `pass` or `human`. The PR is merged, or it is open with a `pass`. A bug that breaks criteria of two issues is two escapes. See [ADR 0099](../adrs/0099-record-each-verifier-escape.md).
- A bug that breaks only a line of a spec or an ADR is no escape, because the verifier fails no PR for such a line.
- `/bug` writes one line for each escape, in the `## Escape` section of the bug's issue: `factory-escape: #<PR> <commit of the verdict> verdict=<pass|human> noted=<yes|no> breaks=#<issue>`. `noted=yes` means that the verdict comment names the fault. `/bug` asks the owner nothing for it.
- `counts.sh` lists each escape of the repo in the `## Counts` section, below the line `Verifier escapes: <N> (pass: <a>, <b> not noted. human: <c>, <d> not noted)`. It reads every `type:bug` issue, because a bug in merged work often has no milestone.

### Settings

- The settings are in `.factory/config` on the trunk. For `BASE_BRANCH`, see [the trunk](trunk.md).
- A setting that can change from run to run comes from the environment. For example, `FACTORY_PARALLEL` goes before `PARALLEL` of `.factory/config`. A setting that the gate reads never comes from the environment. See [ADR 0024](../adrs/0024-run-settings-from-the-environment.md).

- `FACTORY_BUILDER_MODEL` names the model of each builder of an issue: `sonnet` when it is unset or empty. A builder of an issue whose PRs hold two fail verdicts or more uses the session's model. See [ADR 0067](../adrs/0067-every-builder-uses-the-cheaper-model.md).

### Usage

- At the end of each run, `run-milestone` posts a `factory-usage:` comment on each issue of the batch. It gives the usage of each builder and lander of the issue in that run, by role and by model. The comment on the first issue of the batch also gives the run's own usage, with the role `coordination`. When the run of a design review has an empty batch, the run posts its usage on the first refactor issue of the round. With no refactor issue, and in the run of [the retro](retro.md), it posts the usage on the milestone's issue with the lowest number.
- A script reads the usage from the transcripts that Claude Code keeps for the session and its subagents, on the machine where the session runs. When it finds no transcript, the comment says `usage: unknown`, and the run goes on.
- `counts.sh` totals the comments in the `## Counts` section of the milestone PR. It gives one line for each issue, with its rounds, one line for coordination, and a total.
- Each line gives tokens for each model: input, cache writes, cache reads and output. It also gives an estimate in dollars at API list prices.
- The list prices are in one file of the plugin, with the date of the prices.
- The usage of `/shape` isn't counted. See [ADR 0058](../adrs/0058-usage-in-the-counts.md).

### Cloud sessions

- GitHub's proxy in a cloud session refuses tag pushes, branch deletions and writes to refs through the API. It accepts a push to any branch. So GitHub Actions create the lock tags and delete merged branches. See [ADR 0005](../adrs/0005-locks-are-tags-made-by-a-workflow.md).
- The factory calls GitHub only through its REST API, because cloud sessions refuse GraphQL. See [ADR 0001](../adrs/0001-github-only-through-rest.md).
- A session starts from a fresh clone. A cloud environment doesn't include shellcheck, and a setup script for the environment can install it.

## Out of scope

- CI on Windows.
- A dashboard of what needs the owner, and a retro that the owner must start. The milestone PR lists the problems that agents noticed, as notes.
