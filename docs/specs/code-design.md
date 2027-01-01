# Code design

How the factory delivers code that the owner is willing to keep, and not only code that passes its tests.

## Intent

### Core

A milestone delivers code that a later session can change from readable code, the specs and the ADRs alone. The owner agrees the structure before the build, because quality follows a well-defined design. The quantity that matters: design faults that are on the trunk after a milestone merges, and that the owner didn't choose to leave. The second measure is how often the owner must act on such a fault. The third is the usage that this adds to a milestone.

### Derived from the core

- A design fault is code that breaks a written standard. A standard is a principle skill, a line of a spec or an ADR. So a finding about design quotes the standard that the code breaks. See [ADR 0072](../adrs/0072-a-design-fault-breaks-a-written-standard.md).
- A review can find only what a standard covers. So a project with code writes its code standards, or declines them, before its next design that isn't a small change.
- The owner corrects a structure most cheaply before any code exists, and understands it best from a diagram.
- A fault costs the least to stop in the plan, then in the build, and then in a review. So each of these three steps stops faults.
- A builder takes the code that it finds as normal. So a fault that stays in the code spreads.
- No PR causes a design that grows worse by small steps. So one review reads the whole source.
- The factory keeps the code clean with no word from the owner. So it fixes each design fault by default, and asks nothing about it. The owner's one decision is to leave a fault.
- A judgement about design blocks no milestone. It fails no PR, with one exception: [a second copy](#one-place-for-each-piece-of-logic).
- A refactor changes no behaviour. The locked tests prove it, so only the owner's merge changes one of them.

### What would feel wrong

- Many small classes that follow each rule, and that are harder to follow than the code before them.
- A list of classes that the owner must approve.
- A bad structure that the factory finds only after ten issues build on it.
- A list of faults that the owner must sort.
- A list of faults that only grows.
- A fix of a fault that the owner left on purpose.

## Domain model

| Thing | States | What changes them | What it refuses |
|---|---|---|---|
| Design finding | Open, left on purpose, fixed | A design review, a verdict or a builder's note reports it: open. The owner leaves it: left on purpose. It grew after the owner left it, or the owner takes the leave back: open. The code no longer breaks the standard: fixed. | An agent's own choice to leave it. |

- Each design finding that isn't fixed is in the design record. Keeper: the design record. Breaking scene: a review gives 23 findings, the round fixes 20, and the other 3 are written nowhere.
- Only the owner leaves a finding. Keeper: the design record. Breaking scenes: the owner merges with no answer, or a person with no write access answers, and a finding becomes left on purpose.
- The factory doesn't fix or list again a finding that the owner left, unless it grew. Keeper: the design record. Breaking scene: the owner leaves a finding and merges at once, and `/shape` then plans its fix.
- A finding is fixed only when the code no longer breaks the standard. Keeper: the design record. A finding leaves it in two cases only. The PR of its fix merged after a verdict that shows the fix, or the design review read the code and found the fault gone. Breaking scene: a review doesn't notice an old fault, and the fault leaves the record.
- The design review writes its own findings before it reads the design record. Keeper: the design review. Breaking scene: the review reads the record first, and reports only what is in it.

A finding grew when the same place breaks the same standard in a way that the record doesn't describe, such as a fourth job of a class.

## Behaviour

### Code standards

- The docs index has a section `## Code standards`. It links each ADR of the project about code: the layout of the source, what is data, comments, and the size of a file.
- [`/onboard`](onboarding.md) drafts these ADRs when a project has none. `/shape` changes one when a design needs it.
- After the builder writes the code, it reads its own diff once against each ADR that the section links. It fixes each place that breaks one. It writes a `factory-note:` line for a standard that it can't keep. This step fails no PR.
- The builder and the design review read each ADR that the section links. See [ADR 0073](../adrs/0073-shape-drafts-a-projects-code-standards.md) and [ADR 0091](../adrs/0091-onboard-does-the-project-wide-work.md).

### Principles

- `solid-design` applies SOLID to any language: one job for each class, and a new case without a change to the other cases. A stand-in works wherever code asks for its interface. An interface holds only what its users need. Where an interface exists, code depends on it, and not on the class behind it. An interface needs a second user or a stand-in, so a class with neither gets none.
- `names-say-the-job` says that a name tells the reader the job of the thing, and tells it apart from its neighbours.
- `domain-patterns` says which shape a concept of the domain takes in the code. It holds seven patterns: value object, entity, aggregate, repository, factory, domain service and domain event. Each one has a trigger, and applies only when the trigger holds. A small script can need none. See [ADR 0090](../adrs/0090-each-pattern-has-a-trigger.md).
- `/shape`, the builder and the design review use all three.

### The structure

- At gate 1, `/shape` shows the structure of a design that adds, removes or changes a main class. It shows diagrams, not a list of classes. See [ADR 0074](../adrs/0074-show-the-structure-as-diagrams.md).
- A small change that skips the design conversation gets no diagram.
- The diagram groups the main classes by folder. Each box holds a name and its one job. An arrow says which class uses which. The data files are in the diagram, with the class that reads each one.
- Each keeper of a rule in [the domain model](design.md#the-domain-model) is a main class. The diagram gives its job in plain words, and no name of a pattern.
- A design that changes an existing structure gets two diagrams: before and after.
- A diagram has at most 12 boxes. A larger design gets an overview, and one diagram for each part.
- The structure follows `model-the-domain`. It names the one class that works out each fact that two or more parts need, and what the source already has for that fact.
- When two or more issues need the same new logic, one issue builds it. The others depend on that issue. Builders that work at the same time can't see each other's code.
- Before gate 2, `check-criteria` compares the planned structure with the source, in its fresh context. It reports a class that would get a second job from the issues, and a fact that two places would work out. `/shape` fixes each such finding itself, and asks nothing about it. When a fix changes a diagram that the owner agreed to, `/shape` shows the new one with the changeset. See [ADR 0103](../adrs/0103-check-the-structure-before-the-build.md).
- Each issue holds its part of the structure in a `## Structure` section. The section names the pattern of a class that has one, and the existing code that the issue reuses. A builder that departs from it writes a `factory-note:` line that says why.
- An issue's `## Touches` names a folder when its structure puts a new file there.

### Known faults in a plan

- `/shape` reads the design record for the code that a design changes. It puts a refactor for each open finding there first in the milestone. The owner sees the refactor in the changeset, and can cut it. A finding that an open refactor already names gets no second one. See [ADR 0104](../adrs/0104-plan-the-fix-of-a-known-fault-first.md).
- It plans no fix of a finding that the owner left on purpose, or of a finding on code that the design doesn't change.

### One place for each piece of logic

- The verifier fails a PR that adds a second copy of logic. The source has the first copy already, or the PR adds both. See [ADR 0100](../adrs/0100-a-second-copy-of-logic-fails-a-pr.md).
- The finding names both places, each with its file and its lines. It also names a change of a rule that would have to reach both. Two places that look alike and answer different questions are no finding.
- The verifier searches the source of the PR's head and of its base. A test is no source. For an old copy that the PR doesn't add, see [the fix round](#the-fix-round).
- The builder knows this before it writes code. It searches the source for code that already works out what it needs. The body of a PR that adds logic has a line `factory-reuse:` that names what the builder reused, or says that the search found nothing.
- A builder that disagrees with such a finding writes a `factory-note:` line. The line names a change of a rule that would reach only one of the two places. The next verifier judges the line. When that verifier still finds a copy, the finding goes to the fix round, and fails the PR no more. So a dispute costs one more round at most, and never reaches the owner.
- The fail verdict gives the cause `copy`, so the counts of the milestone show these fails by themselves.
- No other code standard fails a PR. A standard that a script can check belongs in the project's check (ADR 0014).

### The design review

- `run-milestone` runs `review-design` once for each milestone that changes source, when each issue is closed and before the milestone PR opens. A refactor that only waits for the owner's merge doesn't hold it up. The review runs in a fresh context, on the session's model. See [ADR 0075](../adrs/0075-one-design-review-for-each-milestone.md).
- It reads all the source of the milestone branch, the code standards, the specs with their domain models, the terms and the principle skills. Code that changes a state without the keeper of its rule breaks a line of the spec. Each finding gives the file and the line, quotes the standard and gives the fix.
- A script shows what a fix would touch. It takes the files that the fix changes or moves, and prints each line of the specs, the ADRs and the locked tests that names one of them. The review runs it for each fix, and reads what it prints before it reports the finding. The verifier does the same for each old copy that it reports. The code alone doesn't show that a decision rejected the fix, or that a locked test copies one of the files. A builder then finds it only after the issue exists, and the fix is lost for that round.
- The finding names each locked test that must change. When a decision rules out the fix, the finding gives another fix that keeps the decision. When there is none, the finding quotes the decision, and the fix round doesn't take it.
- The review reports each place that breaks a written standard. It fails no PR.
- After it writes its findings, the review reads the design record. It checks each finding of the record against the code, and says whether the fault is gone, is still there or grew. It also says which of its own findings the record already holds.
- When the review gives no report in two runs, the `## Design` section of the milestone PR says so, and the PR opens. The record then names the milestone as reviewed.
- An issue that the owner sends back after the milestone PR opens starts no second review. The design record names the last milestone that had a review. So a run that stops before the PR opens doesn't review again.

### The fix round

- After the review, `run-milestone` fixes each open finding, with no word from the owner. It puts at most 10 findings in one refactor issue, and builds the issues one after the other. See [ADR 0101](../adrs/0101-fix-each-design-finding-by-default.md).
- The round also takes each old copy and each disputed copy that a verdict names, and each standard that a builder's note says it couldn't keep. An old copy is a second copy that a PR doesn't add. It fails no PR, and the round takes it also when only a builder's `factory-note: code standard:` line names it and no verdict does. They aren't in the `## Notes` section of the milestone PR.
- The issues get no `check-criteria` and no approval at gate 2, because they change no behaviour. Findings in files that the milestone changed come first.
- The round takes no finding that is already in a refactor that waits for the owner's merge.
- The findings whose fix changes a locked test get one issue of their own, with at most 10 findings, which comes last. The others stay open. At most one such issue waits at a time, so a round creates none while an earlier one waits. Its `## Locked tests` names each such test. For its PR, see [A refactor](merge-gate.md#a-refactor) of the gate.
- A builder leaves out a finding that it can't fix within the limits of a refactor. It also leaves out a finding whose criterion contradicts a spec, an ADR or another criterion. It names each one, with the reason, in a `factory-left-out:` line of the PR body, and the finding doesn't go to the owner. The other fixes merge, and the finding stays open. The verifier fails a refactor of the fix round for a `factory-left-out:` line whose reason isn't true. It fails the PR of any other refactor for such a line. The criterion of a finding that a true line names fails no PR. See [ADR 0102](../adrs/0102-a-refactor-leaves-out-what-it-cant-fix.md).
- When an issue of the round escalates for another reason, `run-milestone` closes the issue unmerged. Its findings stay open. No decision of the owner comes first.
- One review gives one round. No second review follows it. A finding that is still open goes into the round of the next milestone that has a review.
- The milestone PR waits for no merge of the owner. A refactor issue whose PR waits for the owner's merge stays open, and the milestone goes on. When the owner merges the milestone PR first, the refactor that waits moves to the next milestone with its PR.

### The design record

- The file `design-findings.md` in `DOCS_DIR` holds each design finding that isn't fixed. Each one has a number, which no later finding gets. It also has its place, its standard, its fix and its state. The record says whether the fix changes a locked test, and why the last round didn't fix the finding.
- The record reaches the trunk only through a PR that the owner merges, as each doc does. `run-milestone` updates it before it opens the milestone PR.
- The `## Design` section of the milestone PR says how many findings the round fixed. It lists each finding that is still open, with its number and the reason: at most 10, and the number that it leaves out. It links the PR that waits for the owner's merge, when there is one. It asks no question.
- The owner can leave a finding with a comment on the milestone PR that starts with `factory-design: leave` and its number, such as `factory-design: leave 7, 9`. The record keeps what the owner left. A finding that is no bigger than that stays left on purpose. When it grew, it is open again. A leave also closes the refactor that waits for the owner's merge, when that refactor has no other finding.
- `factory-design: fix 7` takes back an earlier leave. The newest answer counts.
- An answer waits on its PR until a session applies it, however many milestones merge. `/shape` and `run-milestone` apply each such answer before they use the record. An answer about a finding that is fixed changes nothing.
- The model of these paths and rules is [code_design.tla](code_design.tla), with [code_design.cfg](code_design.cfg). It covers one finding over three milestones.

### Refactors

- [A refactor](merge-gate.md#a-refactor) of the gate says what an issue with the label `factory:refactor` changes, whether it has a lock, and what its PR must keep.
- `/shape` creates such an issue at the owner's request or for [a known fault](#known-faults-in-a-plan). `run-milestone` creates them in [the fix round](#the-fix-round).
- Its criteria are named changes.

### Rules

- For the rules that judge source files, see [Comments and file size](rules.md#comments-and-file-size).

## Out of scope

- A second design review inside a milestone. The structure that the owner agrees at gate 1 is the main guard.
- A verdict on another code standard. See [One place for each piece of logic](#one-place-for-each-piece-of-logic).
- A script that finds copies. A project can add one to its own check.
- A restructure of this repo's own scripts.
- A standard for one language or one kind of project. It stays in the project.
