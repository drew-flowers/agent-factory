# Code design

How the factory delivers code that the owner is willing to keep, and not only code that passes its tests.

## Intent

### Core

A milestone delivers code that a later session can change from readable code, the specs and the ADRs alone. The owner agrees the structure before the build, because quality follows a well-defined design. The quantity that matters: design faults that the owner finds at the milestone review, and that the factory neither fixed nor listed. The second measure is the usage that this adds to a milestone.

### Derived from the core

- A design fault is code that breaks a written standard. A standard is a principle skill, a line of a spec or an ADR. So a finding about design quotes the standard that the code breaks. See [ADR 0072](../adrs/0072-a-design-fault-breaks-a-written-standard.md).
- A review can find only what a standard covers. So a project with code writes its code standards, or declines them, before its next design that isn't a small change.
- The owner corrects a structure most cheaply before any code exists, and understands it best from a diagram.
- No PR causes a design that grows worse by small steps. So one review reads the whole source.
- A judgement about design fails no PR and blocks no milestone (ADR 0065).
- A refactor changes no behaviour. The locked tests prove it, so only the owner's merge changes one of them.

### What would feel wrong

- Many small classes that follow each rule, and that are harder to follow than the code before them.
- A list of classes that the owner must approve.
- A bad structure that the factory finds only after ten issues build on it.

## Behaviour

### Code standards

- The docs index has a section `## Code standards`. It links each ADR of the project about code: the layout of the source, what is data, comments, and the size of a file.
- [`/onboard`](onboarding.md) drafts these ADRs when a project has none. `/shape` changes one when a design needs it.
- A small change that skips the design conversation gets no diagram.
- The builder and the design review read each ADR that the section links. See [ADR 0073](../adrs/0073-shape-drafts-a-projects-code-standards.md) and [ADR 0091](../adrs/0091-onboard-does-the-project-wide-work.md).

### Principles

- `solid-design` applies SOLID to any language: one job for each class, and a new case without a change to the other cases. A stand-in works wherever code asks for its interface. An interface holds only what its users need. Where an interface exists, code depends on it, and not on the class behind it. An interface needs a second user or a stand-in, so a class with neither gets none.
- `names-say-the-job` says that a name tells the reader the job of the thing, and tells it apart from its neighbours.
- `domain-patterns` says which shape a concept of the domain takes in the code. It holds seven patterns: value object, entity, aggregate, repository, factory, domain service and domain event. Each one has a trigger, and applies only when the trigger holds. A small script can need none. See [ADR 0090](../adrs/0090-each-pattern-has-a-trigger.md).
- `/shape`, the builder and the design review use all three.

### The structure

- At gate 1, `/shape` shows the structure of a design that adds, removes or changes a main class. It shows diagrams, not a list of classes. See [ADR 0074](../adrs/0074-show-the-structure-as-diagrams.md).
- The diagram groups the main classes by folder. Each box holds a name and its one job. An arrow says which class uses which. The data files are in the diagram, with the class that reads each one.
- Each keeper of a rule in [the domain model](design.md#the-domain-model) is a main class. The diagram gives its job in plain words, and no name of a pattern.
- A design that changes an existing structure gets two diagrams: before and after.
- A diagram has at most 12 boxes. A larger design gets an overview, and one diagram for each part.
- Each issue holds its part of the structure in a `## Structure` section, which names the pattern of a class that has one. A builder that departs from it writes a `factory-note:` line that says why.
- An issue's `## Touches` names a folder when its structure puts a new file there.

### The design review

- `run-milestone` runs `review-design` once for each milestone that changes source, when each issue is closed and before the milestone PR opens. The review runs in a fresh context, on the session's model. See [ADR 0075](../adrs/0075-one-design-review-for-each-milestone.md).
- It reads all the source of the milestone branch, the code standards, the specs with their domain models, the terms and the principle skills. Code that changes a state without the keeper of its rule breaks a line of the spec. Each finding gives the file and the line, quotes the standard and gives the fix. It also says whether the fix changes a locked test.
- `run-milestone` puts at most 10 findings into one refactor issue, and builds it. The issue gets no `check-criteria` and no approval at gate 2, because it changes no behaviour. It takes only findings whose fix changes no locked test, and first those in files that the milestone changed.
- The milestone PR lists the other findings in its `## Design` section: at most 10, and the number that it leaves out.
- When the refactor issue escalates, or its builder stops, `run-milestone` closes the issue unmerged and lists its findings. No decision of the owner comes first. When the review gives no report in two runs, the section says so. In each case the milestone PR opens.
- An issue that the owner sends back after the milestone PR opens starts no second review. When the review gave no refactor issue and the run stops before the PR opens, the next run reviews again, because no issue or PR holds the result.

### Refactors

- An issue with the label `factory:refactor` changes structure and no behaviour. `/shape` creates one at the owner's request, and `run-milestone` creates one for the design review.
- Its criteria are named changes. It has no lock of its own. [The gate](merge-gate.md#a-refactor) says what its PR must keep.

### Rules

- Two [rules](rules.md) judge source files: `comments.sh` and `file-size.sh`. A project turns each one on. See [ADR 0077](../adrs/0077-rules-for-comments-and-file-size.md).

## Out of scope

- A second design review inside a milestone. The structure that the owner agrees at gate 1 is the main guard.
- A restructure of this repo's own scripts.
- A standard for one language or one kind of project. It stays in the project.
