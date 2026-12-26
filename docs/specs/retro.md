# The retro

What a milestone teaches the factory, and how it reaches the agents that build the next one.

## Intent

### Core

Each milestone leaves the project easier to work in than it found it. The factory looks back by itself, finds what kept going wrong, and proposes the change that would have prevented it. The quantity that matters: kinds of problem that come back in a later milestone.

### Derived from the core

- One problem is a bug. The same kind of problem in several places is a theme, and only a theme teaches something general.
- A step that someone must remember to run doesn't run. So the retro is a part of each milestone, and no command starts it.
- A lesson helps only when an agent reads it at the right moment. So it goes where agents already look, and no file of lessons exists.
- Text that builders load has a cost on each issue from then on. So a lesson is general, and changing or removing text comes before adding text.
- More text didn't help a theme that already had a rule. So the next proposal takes a different form.
- The owner decides what the project's rules are. So the retro proposes, and only the owner's merge accepts.

### What would feel wrong

- A builder reads about one bug six months after its fix.
- A rule for each small correction.
- A retro that finds a theme in each milestone, because a retro ran.
- A milestone PR that waits for a discussion about lessons.

## Domain model

| Thing | States | What changes them | What it refuses |
|---|---|---|---|
| Lesson | Proposed, accepted, rejected | The retro opens the lessons PR: proposed. The owner merges that PR: accepted. The owner closes it with no merge: rejected. | An agent's own acceptance. |

- An agent follows a lesson only after the owner accepts it. Keeper: the lessons PR. Breaking scene: the retro commits a lesson to the milestone branch, and a builder follows it before the owner reads it.
- A lesson holds no history. Keeper: the retro. Breaking scene: a skill tells each builder about a bug that a past milestone fixed.
- An accepted lesson reaches the trunk. Keeper: the next run of `run-milestone`. Breaking scene: the owner merges the milestone PR first, and then the lessons PR. The lesson lands on a branch that nobody merges again.
- The retro doesn't propose a rejected lesson again. Keeper: the retro. Breaking scene: the owner closes the lessons PR, and the next milestone opens the same one.

## Behaviour

### When it runs

- `run-milestone` runs the retro once for each milestone, after [the fix round](code-design.md#the-fix-round) and before it opens the milestone PR. It runs in a fresh context, on the session's model. See [ADR 0105](../adrs/0105-a-retro-in-each-milestone.md).
- It reads what happened since the milestone PR before this one opened. So it also reads what the owner wrote in their last review, and the bugs that came after it.
- A milestone gets one lessons PR at most. When a run stops before the milestone PR opens, and there is no lessons PR yet, the next run does the retro again.
- When it gives no report in two runs, the milestone PR says so, and opens.

### What it reads

- The issues of the milestone, the escalations and the owner's decisions, the fail verdicts, the design findings, the notes and the bugs.
- The same for the three milestones before, to compare `(agent)`.
- Each earlier lessons PR, accepted or rejected.
- The docs that agents load: the specs, the ADRs, `CLAUDE.md`, the project's own skills and the check. A theme can already have a rule there.

### Themes

- A theme is a cause that at least two separate cases share `(agent)`. At least one of the cases is new, so it came after the milestone PR before this one opened. Two findings of one PR are one case.
- The retro names the cause, and not the symptom. It asks what would have prevented each case.
- A theme that an open milestone already works on gets no proposal. A queue issue is a case of a theme, and not work on it.
- No theme gives no proposal, and no lessons PR.

### Lessons

- The retro proposes at most three lessons `(agent)`. It picks those that would have prevented the most cases.
- A lesson is a change to a doc that agents already load. It is an ADR, a line of a spec, `CLAUDE.md`, a skill of the project or a rule of the check. The retro looks first for text to change, to merge or to remove.
- A lesson names no issue, PR, milestone, date, person or bug. It says what to do in a kind of case, and why.
- When the project already has a rule for the theme, the proposal takes a different form. Examples are a check that fails, one place in the code that keeps the rule, or the removal of a rule that doesn't work.
- A fresh agent reads each lesson alone. It says what the lesson asks for, and names a new case where it applies. When the agent can't do both, the retro writes the lesson again once, and then drops it.
- A lesson that needs a build, such as a new kind of test, records the decision only. The PR body names the build. After the owner accepts the lesson, the next `/shape` makes one queue issue of it.
- The retro changes no source of the product and no test. It runs the check once on its branch, and drops a lesson that fails it.

### The lessons PR

- The retro opens one PR for its lessons, `Lessons: <title of the milestone>`, from the branch `retro-<M>` into `milestone-<M>`. Each lesson is one commit.
- The PR body gives the evidence, which no builder loads. For each lesson, it gives the theme and each case with a link. It names the earlier milestones with the same theme, and what the lesson would have changed. It also names each theme that got no proposal, and why.
- Only the owner merges it. No verifier and no gate runs on it, because the owner judges each lesson.
- A merge accepts every lesson in the PR. A close rejects them. When the owner wants only some of them, they say so in a conversation, and the session removes the others from the branch and from the PR body.
- The milestone PR never waits for the lessons PR. Its section `## Lessons` links the lessons PR, or says why there is none. It asks nothing.
- The owner can merge the two PRs in either order. When the milestone PR merged first, the next run of `run-milestone` acts on the lessons PR of the earlier milestone. It changes the base of an open one to its own milestone branch. It merges an accepted one that isn't on the trunk into its own milestone branch. The old branch then stops no run.

### A theme about the factory

- In a project that only installs the plugin, no file of the project can change the factory's own skills. So the section `## Lessons` of the milestone PR names such a theme in one line for the owner.
- That line says what the factory should do, in general words. It names nothing of the project, because the owner may take it to a public place.

## Out of scope

- A command that the owner runs for a retro.
- A score of a milestone or of an agent.
- A file of lessons.
- A comparison between projects.
