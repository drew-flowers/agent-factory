# Design

How `/shape` draws out what the owner means, and turns it into a design that builders can build at its best.

## Intent

### Core

`/shape` finds what a request is for before it decides any detail, and derives the details from that purpose. The quantity that matters: how much of the owner's intent reaches the criteria, against how many questions the owner must answer.

### Derived from the core

- Every design starts from its purpose, from a one-line fix to a new product. A request names details. The purpose is the reason for the details, so `/shape` finds the purpose first.
- `/shape` researches before it asks. The owner rarely gives the full details of what they want, and the code, the docs and the history answer many questions. So a question that the repo answers costs the owner time and adds nothing.
- A parameter with no derivation is a question. A feature that serves no purpose is a candidate to cut.
- A criterion is a promise that the gate keeps on every later PR. So `/shape` gives each criterion thought in proportion to its upkeep: what each later run pays to keep it. Effort on a guard follows the evidence of its fault. The principle skill `effort-in-proportion-to-evidence` names this.
- The right decisions follow from the overall intent, the repo, and sound technical principles and architecture, which the principle skills name. So a question or an escalation that these settle is a fault.
- Every decision follows one principle. Look downstream from the intent, bring in good practice, and build in a way that later agent sessions can build on. The principle skill `downstream-from-intent` names it, other principle skills name narrower ones, and an agent cites one where it changed a choice. See [ADR 0035](../adrs/0035-principles-are-skills.md). A question that this principle answers doesn't reach the owner. An example is whether a doc links an ADR or quotes it.
- The factory's milestones are ambitious. A milestone's outcome is something that the owner can try, and that only the whole milestone delivers. Its issues are sized by behaviour, not by lines.
- The owner's words keep the scope that the owner meant. A clarification changes only the design that it clarifies, and becomes a rule, a criterion or a number only with the owner's agreement. An example illustrates a criterion, and the criteria cover the class that the purpose names: a property for the class, or an example criterion for each case of it. An example criterion covers only the state that it names (ADR 0059). The principle skills `clarifications-keep-their-scope` and `criteria-fit-the-purpose` name this.
- A change reads as one design: it changes each place that its idea touches. The history of the idea goes in the ADRs, the issues and the commits. The principle skill `from-first-principles` names this.

### What would feel wrong

- A design that zooms in on details and never states what the thing is for.
- A chain that is a form: headings of boilerplate, more questions for the owner, and a long conversation about a one-line fix.
- A more ambitious version that `/shape` offers, while the issues and the PRs stay as small as before.
- Trivial questions and escalations: a question about form or about a detail that good practice settles.
- A method that works on the example in its own text, and not on a project it hasn't seen.
- A promise that each later run pays for, and that got one line of thought in `/shape`.

## Behaviour

### The purpose chain

Each link of the chain comes from the link above it:

1. **Purpose:** what the thing tests, measures or changes for its user.
2. **Core loop:** the cycle that the user goes through.
3. **The quantity that matters:** the one or two measures that the purpose depends on.
4. **Invariants:** rules that must always hold for the purpose to hold.
5. **Parameters:** values derived from the invariants, each with its derivation.
6. **Features:** each one judged against the purpose. It serves the purpose, is adjacent to it, is neutral, or contradicts it. An adjacent feature is the owner's decision.

A link that adds nothing to a design is left out. A small change's playback is one line: "This serves <a Core line>. It keeps <an invariant>." See [ADR 0028](../adrs/0028-designs-start-from-purpose.md).

### Drawing out the intent

1. `/shape` builds the chain from the spec's Core, the ADRs, the code, closed issues and the history. It notes the source of each link: a doc it quotes, a file it names, or a guess that it marks `(agent)`.
2. It plays the chain back as a hypothesis, from the top. The guesses come first, because they are the questions.
3. It asks only what the repo, the intent and the principles can't answer. It asks one question at a time, from the top of the chain. It doesn't ask about a detail until the link above it is settled.
4. A question asks the owner to recognise, not to recall. It offers two versions to choose between, or one real scenario. Or it asks: "If this does everything here and misses the point, what was the point?"
5. If the area's spec has no Core, `/shape` drafts one from the code and the docs. The owner approves it, and the spec records it.
6. Then `/shape` fills the gaps through the chain.

### The domain model

- After the purpose chain, and before the structure, `/shape` drafts the domain model of what the design changes. The model says what is true of the product, not how the code does it. See [ADR 0089](../adrs/0089-a-domain-model-before-the-structure.md).
- For each main thing, the model gives its states, what changes them and what the thing refuses. For each rule, it gives the keeper: the one thing that makes sure the rule holds. For example: "A tile holds one thing at most. The board keeps this rule."
- Each rule also gives its breaking scene: the smallest scene that would show the rule broken. For example: "A piece moves onto a tile that already holds one." The owner corrects the scene with the rule, and the criterion of the rule uses it. See [choosing tests](choosing-tests.md).
- `/shape` drafts a model when a design adds or changes a thing with states, or a rule that covers several things. Each other design has none.
- The owner sees each line that the design adds or changes, in plain words, with each guess marked `(agent)`. The owner corrects them before `/shape` draws the structure, and gate 1 approves both. A small change shows a line only when it changes that line.
- The model is the section `## Domain model` of the area's spec. A thing has its model in one spec, and another spec links it. The section `## Domain model` of the docs index links each spec that has one.
- Each line that the design adds or changes has a criterion or an out-of-scope line. `/shape` lists these lines in the changeset that it gives `check-criteria`, which reports each line that has neither.
- The rules of the domain model give a model check its promises, and the changes give it its paths.
- When the build shows that a line of the model is wrong, the builder escalates, because the line is part of a spec. When the build shows a thing that the model lacks, and no line is wrong, the builder writes a `factory-note:` line.

### Terms

- `## Terms` of the docs index is the one place that defines a term of the product. A line gives the term and its meaning, and names after `Not:` each neighbour that a reader could take it for. See [ADR 0088](../adrs/0088-one-place-defines-each-term.md).
- `/shape` proposes each new or changed term with the design, and the owner approves it at gate 1. In a small change, the owner approves it at gate 2. The criteria, the specs and the code then use that word.
- `/bug`, `check-criteria`, the builder, the verifier and the design review read the section. The verifier reads it from the PR's base.
- `check-criteria` reports a word of a criterion that neither a term nor a spec of the issue defines, when two readings of the word give different results for that criterion. It also reports two words for one thing.
- For the verifier, a wrong word in a PR is a note for the owner, not a fail. The design review can fix it, as it fixes its other findings.

### The more ambitious version

After the chain is settled, `/shape` states the request as scoped. Then it judges, from the chain, whether a more ambitious version serves the purpose:

- If one does, `/shape` states it, marked `(agent)`, with the checks that it would need. The owner chooses one version, or something between.
- If the scoped change already serves the purpose, `/shape` says so in one line.

The more ambitious version can be a bigger outcome, the same outcome built deeper, or both. For a bug fix, it can be an analysis of the root cause that leads to a refactor. See [ADR 0029](../adrs/0029-offer-the-more-ambitious-version.md).

### Kinds of criterion

| Kind | Form | What the locked test does |
|---|---|---|
| Example | Example: given <state, with each input that the result depends on>, when <action>, then <result>. | It runs the case. The example covers only the state that it names. |
| Property | For every input in <a class with named edges and states>, <rule> holds. | It runs a chosen scene for each edge and each state. It draws inputs only when the criterion has a line `Drawn:`. |
| Budget | <measure> on <fixture> is at most <number>. | It runs a measurement, locked with the tests. |
| Differential | The output equals <reference> on <corpus>. | It runs both and compares them. |
| Named change | `<file>`: <the change>. | No locked test. The verifier reads the diff for it. |
| Human check | The owner <does something> and sees <result>. | No locked test. The verifier lists it for the owner. |

A criterion about prose names a file and the change in it, or is a human check. See [skill changes](skill-changes.md#criteria).

### Promises

- Upkeep is what each later run pays to keep a promise. Examples are a CI job on a runner of its own, a platform, a service outside the repo, and a tool that the check needs.
- In the changeset, each criterion with upkeep carries its upkeep and its evidence. Evidence is a fault seen in a real run, or the owner's request. A criterion with no evidence says so. The owner keeps it or cuts it at gate 2. See [ADR 0037](../adrs/0037-mark-each-promise-with-its-upkeep-and-evidence.md).
- A big promise that the owner didn't ask for by name is a sign that the design needs more research. Before the changeset, `/shape` researches it: the evidence for its fault, and a way to keep the intent with less upkeep. Then it asks the owner a question of its own, with what it found.

A budget criterion states its measurement: the runs, the lowest and the highest median, and the limit. Each median is the median of the budget's measurement in one run of the check, under the check's own load. The medians come from at least 5 runs. The limit is above the highest median by at least the spread of the medians. If a budget criterion has no measurement, its number has no derivation, and `/shape` asks the owner about it. See [ADR 0049](../adrs/0049-a-limit-clears-its-measured-spread.md).

A criterion still names the inputs that it covers. [Choosing tests](choosing-tests.md#drawn-inputs) says when a criterion asks for drawn inputs. An invariant of the chain becomes a property or a budget criterion.

An example names each input that its result depends on, such as the air around a puddle, and covers only that state. Each input that it doesn't name takes the value of its scene. A claim for a class of states is a property. See [ADR 0059](../adrs/0059-an-example-covers-the-state-it-names.md).

### Model checks

When a design adds a path, an actor or a promise to an area where several of them must hold together, `/shape` offers a model check. Each confirmed bad path becomes a criterion, or an out-of-scope line when the owner accepts it. See [model checks](model-checks.md).

### Structure and code standards

For a request that changes code, `/shape` shows the structure as diagrams at gate 1, and `check-criteria` checks it before gate 2. `/shape` also plans the fix of a known design fault first, when the design changes the code that has it. See [code design](code-design.md#the-structure). Before a design starts, `/shape` can offer [`/onboard`](onboarding.md#the-offer).

### Issues

- An issue is one change that a user or a caller could notice, with as many criteria as it needs. A refactor is the one exception. The owner asks for it, or it fixes an open [design finding](code-design.md#known-faults-in-a-plan). See [ADR 0030](../adrs/0030-issues-sized-by-behaviour.md) and [ADR 0076](../adrs/0076-a-refactor-has-no-lock-of-its-own.md).
- The issues of a milestone are in an order that lets a person use its slice from start to finish as early as possible. See [choosing tests](choosing-tests.md#use-before-scale).
- The builder implements what the criteria require, with the design that it would want to maintain.
- An issue that changes only prose has the label `factory:no-lock`, which `/shape` gives it and the owner approves at gate 2. Its criteria are named changes and human checks. An issue that changes code and prose keeps locked tests for the code, except a refactor.
- Before it creates an issue, `/shape` searches the locked tests for any that pin a behaviour that the issue changes. The issue names them. The owner retires or changes them before the issue starts, because a builder can't (ADR 0027). A refactor is the exception. An issue with the label `factory:refactor` has no lock of its own. Its builder may change the files that its `## Locked tests` names. When the PR changes a file in `ACCEPTANCE_DIR`, only the owner merges it (ADR 0076).
- Before gate 2, `/shape` invokes `check-criteria`, which checks the draft criteria in a fresh context. Its probes are throwaway runs, searches and readings of the build branch. They find each criterion that the code, the locked tests, the specs or another criterion contradicts. They also find each line of the specs and the skills that states a rule that an issue changes, and that no criterion names (ADR 0069). The section "Kinds of probe" of `skills/check-criteria/SKILL.md` is the one list of the kinds of probe. The owner settles each finding at gate 2, with the measured value beside each number. `/shape` settles a finding about the structure itself ([ADR 0103](../adrs/0103-check-the-structure-before-the-build.md)). See [ADR 0045](../adrs/0045-check-the-criteria-in-a-fresh-context.md) and [ADR 0060](../adrs/0060-run-the-example-before-approval.md).
- Each `risk:high` issue has a `## Risk` section, with one line for each specific thing that makes it high risk. The gate's flag quotes it. See [ADR 0048](../adrs/0048-a-flag-names-its-reason.md).
- Each question and each escalation names the link of the chain that it is about. It also says why the intent, the repo and the principles don't settle it, and has a `factory-considered:` line.
- Each `(agent)` decision in a playback names the principle that changed it, when one did.

### Specs

- A spec's `## Intent` starts with a **Core**: one or two sentences, with the quantity that matters.
- **Derived from the core** lists each invariant and parameter, with its reasoning.
- `/bug` quotes the line that a bug breaks: a criterion of a closed issue, or a line of a spec or an ADR. It also quotes the purpose that the line serves: the spec's Core or derived line, or the Goal of the issue. The bug's criteria cover the cases that the purpose names, not only the reproduction.
- `/lab` takes a derived number that depends on feel or on human limits, as an experiment card. The card states the derivation of the number from the Core.

## Out of scope

- Skills for one kind of project, such as game development. They stay in the project, or in a plugin of their own.
- An example from one project in the text of the skills, such as Chrome's offline dinosaur game or Flora.Hopper. The method must work on a project that it hasn't seen.
