# Agent factory

A spec-driven software factory for Claude Code, packaged as a plugin.

Most teams use coding agents one prompt at a time, with a person watching each step. This plugin turns the agent into a delivery process instead. You approve what "done" means, the factory builds and proves each piece of work without you, and you review the result once, as a single pull request per milestone.

The hard part isn't getting an agent to write code. It's trusting the result when nobody watched it being written. Every skill here exists to make that trust earned rather than assumed.

## How it works

```mermaid
flowchart LR
    onboard["/onboard<br/>set up the project,<br/>and keep it up to date"] --> shape
    idea([Idea or brain dump]) --> lab["/lab<br/>explore what can't<br/>be settled on paper"]
    idea --> shape
    lab -- ready topic --> shape["/shape<br/>design, roadmap,<br/>testable issues"]
    shape -- "gate 1: design<br/>gate 2: issues" --> owner1{{Owner approves}}
    owner1 --> run["/run-milestone<br/>coordinates issues"]
    run --> work["/work-issue<br/>tests first, locked,<br/>then implementation"]
    work --> verify["/verify-pr<br/>fresh context,<br/>records a verdict"]
    verify -- fail --> work
    verify -- pass --> gate["merge-gate.sh<br/>fixed rules"]
    gate --> run
    run -- milestone done --> review{{Owner reviews<br/>one milestone PR}}
    review -- broke something approved --> bug["/bug"] --> run
    review -- wants something new --> shape
```

| skill | what it does |
|---|---|
| [onboard](skills/onboard/SKILL.md) | Set up the factory in a project, or refresh it after an upgrade of the plugin: the installed files, the check, the code standards, and the terms and domain model of the code that exists, which you correct one area at a time. It opens one PR for you to merge. |
| [lab](skills/lab/SKILL.md) | Explore a design with the owner before it's ready for shape: enumerate systems and how they interact, choose how deep each goes, and build and review small throwaway experiments. Keeps a system catalog, interaction matrix and topic journals across sessions. |
| [shape](skills/shape/SKILL.md) | Turn what you want, from one change to a brain dump for a whole project, into an agreed design, an ordered roadmap of milestones, and testable GitHub issues for the next one. It can check a design with a model, which tries every order of the design's paths. Rework the plan or existing issues whenever your picture changes. |
| [check-criteria](skills/check-criteria/SKILL.md) | Check the draft criteria of a changeset in a fresh context, before you approve them, with the verifier's kinds of probe. `/shape` runs it before it shows you the changeset. |
| [bug](skills/bug/SKILL.md) | File a bug against what you already approved: reproduce it, quote the criterion it breaks, and queue a fix whose tests must fail before it. Anything not covered goes to shape. |
| [run-milestone](skills/run-milestone/SKILL.md) | Work through a milestone without you, one issue at a time or several in parallel when they touch different files, then open one PR for you to review. Before it opens that PR, it runs a retro. Run it with `/loop`. |
| [work-issue](skills/work-issue/SKILL.md) | Build one issue to a PR: acceptance tests first and locked, then implementation, then a fixed-rule merge gate. |
| [verify-pr](skills/verify-pr/SKILL.md) | Check a PR against its issue in a fresh context and record a verdict for the gate. |
| [review-design](skills/review-design/SKILL.md) | Read all the source of a milestone in a fresh context and report each place that breaks a written standard. `/run-milestone` runs it once before the milestone PR, fixes the findings in a round of refactor issues, and keeps the rest in the design record. |
| [retro](skills/retro/SKILL.md) | Look back at a milestone in a fresh context, and propose lessons from the problems that came back, in a PR that you merge or close. `/run-milestone` runs it, so you need no command for it. |
| [ste](skills/ste/SKILL.md) | Write or rewrite text the owner has to review, so that it reads one way only. Applies the sentence rules of Simplified Technical English and removes the shorthand a long session leaves behind. |

`ste` isn't a stage in the diagram. The other skills call it wherever text reaches the owner: the drafts of `/onboard`, both `/shape` gates, a lab handoff, a filed bug, an escalation and the milestone PR. You can also run it yourself on any text or file, for example `/ste docs/plan.md`.

## Design principles

Each rule exists to stop a specific way that autonomous agents fail.

- **The owner approves twice, and only twice.** Once when the design and issues are agreed, and once at the milestone review. Everything between is the factory's job, so acceptance criteria matter more than any later code review.
- **Agent defaults must not pass for owner decisions.** The likeliest failure is a product that passes every check and still isn't what the owner pictured. `/shape` and `/lab` mark everything the agent invented, so the owner can see what's theirs and what isn't.
- **What the owner approves must read one way.** The owner approves text, and the factory builds from it. A sentence with two readings gets one approved and the other built, and after a long session the agent can't see its own shorthand. `/ste` rewrites gate text for a reader who has only the page.
- **Tests are written first, then locked.** Acceptance tests come from the issue alone, must fail before implementation, and are locked with a branch before any code is written. A hook blocks edits to them, and the merge gate checks their contents. If code and test disagree, the code changes. Fixing a genuinely broken test is allowed, twice, and every amendment is judged by the verifier.
- **Nobody grades their own work.** `verify-pr` runs in a forked context with no plan or history, and judges the PR against the issue alone. The builder never fixes code to satisfy itself, and the verifier never fixes anything.
- **A PR can't change its own rules.** `merge-gate.sh` is a script, not a model. It reads its config and check command from the trunk, so nothing in the PR under review can weaken the gate.
- **Report only what makes the product wrong.** A reviewer told to find problems always finds something, and fixing every remark adds needless code. The verifier skips style and reports correctness.
- **When unsure, ask a person.** Anything judged by feel, or that can't be cheaply undone, is `risk:high` and waits for the owner. A verdict the verifier can't prove is `human`, never `pass`.
- **Escalate intent, not choices.** An agent that's stuck, or whose fix needs a behaviour that a criterion's words don't give, judges its options by three tests: the option best serves the issue's goal, it is the easiest to maintain, and it is the most consistent with the existing patterns. When one option is the best on all three, and it agrees with the specs, the ADRs and the milestone's other open issues, the agent takes it and records the choice for the milestone review. The agent asks the owner only about intent, about a change to a spec or an ADR, and about work that only the owner can do. An agent whose question is already answered by the issue, the spec or the code takes that answer and keeps going.
- **Scope doesn't move mid-flight.** Once an issue starts, its criteria are fixed. New requests are collected for the next `/shape`, not squeezed into the current PR.

## Quick start

Requirements: [Claude Code](https://claude.com/claude-code), a git repo with a GitHub remote, and the [GitHub CLI](https://cli.github.com/) (`gh`) signed in. Python 3 is optional: `/ste` uses it for its linter. Java is optional: the model check of `/shape` and `/lab` uses it.

```
/plugin marketplace add drew-flowers/agent-factory
/plugin install agent-factory@agent-factory
```

Then, in your project:

1. Run `/onboard`. It sets up the factory: `.factory/config`, a test-lock hook, labels and a `## Factory` section in `CLAUDE.md`. It fills in `.factory/check.sh` with your project's real verification command (build, lint, tests). The whole factory trusts this one command, so make it strict. It drafts your code standards, and for a project with code, its terms and domain model. You correct the drafts, then merge its PR. Run it again after you upgrade the plugin.
2. Run `/shape <what you want>`, and work through the design with `/shape`. It writes specs, ADRs and a roadmap of milestones in the `docs/` folder, and the issues for the next milestone, with testable acceptance criteria.
3. Say yes when `/shape` offers to start the milestone, or run `/loop /run-milestone <M>` yourself, and come back to one pull request.

`.factory/config` controls the trunk, auto-merge, the acceptance test directory, the PR size limit, protected paths, and how many issues build in parallel.

The trunk is the branch the factory merges work into. By default it's the repo's default branch on GitHub. If your team merges work into `develop` and later releases `develop`, set `BASE_BRANCH=develop` in `.factory/config` on the default branch. The factory then cuts milestone branches from `develop` and opens milestone PRs into it, and never merges into the default branch.

You can type each skill's command, or ask for it in your own words. When one skill leads to another, such as a lab topic that is ready for `/shape`, the agent asks you, and your yes starts it.

## Limitations

- **Claude Code only.** The skills rely on Claude Code features such as forked contexts, hooks and `/loop`.
- **GitHub only.** Issues, milestones, labels and PRs are the factory's state, through `gh`.
- **Hooks don't run everywhere.** Where Claude Code doesn't load a repo's hooks, the test-lock hook doesn't warn a builder that it is changing a locked test. The merge gate still refuses the PR, because it runs from the trunk's copy and reads the locks from origin.
- **It's only as good as the check.** If `.factory/check.sh` doesn't catch a failure, nothing downstream will. Domain skills that make failures visible, for a specific framework or UI stack, are worth pairing with it.
- **Clear text isn't correct text.** `/ste` fixes how a plan reads, not what it says. A vague criterion comes back as a question for the owner, not as a better criterion. It follows the sentence rules of ASD-STE100 but isn't a certified STE tool.
- **Taste still needs a person.** The factory flags work judged by feel for the owner instead of pretending to prove it.

## License

[MIT](LICENSE). The `ste` skill is adapted from [danyuchn/asd-ste100-skill](https://github.com/danyuchn/asd-ste100-skill), also MIT: see [its notice](skills/ste/UPSTREAM.md).
