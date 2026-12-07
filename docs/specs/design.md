# Design

How `/shape` draws out what the owner means, and turns it into a design that builders can build at its best.

## Intent

### Core

`/shape` finds what a request is for before it decides any detail, and derives the details from that purpose. The quantity that matters: how much of the owner's intent reaches the criteria, against how many questions the owner must answer.

### Derived from the core

- Every design starts from its purpose, from a one-line fix to a new product. A request names details. The purpose is the reason for the details, so `/shape` finds the purpose first.
- `/shape` researches before it asks. The owner rarely gives the full details of what they want, and the code, the docs and the history answer many questions. So a question that the repo answers costs the owner time and adds nothing.
- A parameter with no derivation is a question. A feature that serves no purpose is a candidate to cut.
- The right decisions follow from the overall intent, the repo, and sound technical principles and architecture, which [the principles](../principles.md) name. So a question or an escalation that these settle is a fault.
- Every decision follows one principle. Look downstream from the intent, bring in good practice, and build in a way that later agent sessions can build on. [The principles](../principles.md) name it and the others that settle decisions, and an agent cites one where it changed a choice. See [ADR 0033](../adrs/0033-name-the-principles-that-settle-decisions.md). A question that this principle answers doesn't reach the owner. An example is whether a doc links an ADR or quotes it.
- The factory's milestones are ambitious. A milestone's outcome is something that the owner can try, and that only the whole milestone delivers. Its issues are sized by behaviour, not by lines.
- A rule that may no longer be needed is measured, not dropped.

### What would feel wrong

- A design that zooms in on details and never states what the thing is for.
- A chain that is a form: headings of boilerplate, more questions for the owner, and a long conversation about a one-line fix.
- A more ambitious version that `/shape` offers, while the issues and the PRs stay as small as before.
- Trivial questions and escalations: a question about form or about a detail that good practice settles.
- A method that works on the example in its own text, and not on a project it hasn't seen.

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
3. It asks only what the repo, the intent and [the principles](../principles.md) can't answer. It asks one question at a time, from the top of the chain. It doesn't ask about a detail until the link above it is settled.
4. A question asks the owner to recognise, not to recall. It offers two versions to choose between, or one real scenario. Or it asks: "If this does everything here and misses the point, what was the point?"
5. If the area's spec has no Core, `/shape` drafts one from the code and the docs. The owner approves it, and the spec records it.
6. Then `/shape` fills the gaps through the chain.

### The more ambitious version

After the chain is settled, `/shape` states the request as scoped. Then it judges, from the chain, whether a more ambitious version serves the purpose:

- If one does, `/shape` states it, marked `(agent)`, with the checks that it would need. The owner chooses one version, or something between.
- If the scoped change already serves the purpose, `/shape` says so in one line.

The more ambitious version can be a bigger outcome, the same outcome built deeper, or both. For a bug fix, it can be an analysis of the root cause that leads to a refactor. See [ADR 0029](../adrs/0029-offer-the-more-ambitious-version.md).

### Kinds of criterion

| Kind | Form | What the locked test does |
|---|---|---|
| Example | Given <state>, when <action>, then <result>. | It runs the case. |
| Property | For every input in <a class with named edges>, <rule> holds. | It generates inputs from the class, with a fixed seed. |
| Budget | <measure> on <fixture> is at most <number>. | It runs a measurement, locked with the tests. |
| Differential | The output equals <reference> on <corpus>. | It runs both and compares them. |
| Eval | In <scenario>, the agent <does or doesn't do something>. | No locked test. The verifier runs the scenario with [the eval runner](evals.md). |
| Human check | The owner <does something> and sees <result>. | No locked test. The verifier lists it for the owner. |

A criterion about what prose makes an agent do is an eval or a human check. A test that finds a phrase in a skill proves only that the phrase is there. A text test pins only an interface: text that a tool reads, such as a line prefix or a label name. See [ADR 0032](../adrs/0032-judge-prose-by-what-it-makes-an-agent-do.md).

A criterion still names the inputs that it covers. A generator over a named class is one way to name them. An invariant of the chain becomes a property or a budget criterion.

### Issues

- An issue is one change that a user or a caller could notice, with as many criteria as it needs. See [ADR 0030](../adrs/0030-issues-sized-by-behaviour.md).
- The builder implements what the criteria require, with the design that it would want to maintain.
- An issue that changes only prose has the label `factory:no-lock`, which `/shape` gives it and the owner approves at gate 2. Its criteria are evals and human checks. An issue that changes code and prose keeps locked tests for the code.
- Before it creates an issue, `/shape` searches the locked tests for any that pin a behaviour that the issue changes. The issue names them. The owner retires or changes them before the issue starts, because a builder can't (ADR 0027).
- Each question and each escalation names the link of the chain that it is about. It also says why the intent, the repo and [the principles](../principles.md) don't settle it, and has a `factory-considered:` line.
- Each `(agent)` decision in a playback names the principle that changed it, when one did.

### Specs

- A spec's `## Intent` starts with a **Core**: one or two sentences, with the quantity that matters.
- **Derived from the core** lists each invariant and parameter, with its reasoning.
- `/bug` quotes the line of the Core, or the derived line, that a bug breaks.
- `/lab` takes a derived number that depends on feel or on human limits, as an experiment card.

## Out of scope

- Skills for one kind of project, such as game development. They stay in the project, or in a plugin of their own.
- An example from one project in the text of the skills, such as Chrome's offline dinosaur game or Flora.Hopper. The method must work on a project that it hasn't seen.
