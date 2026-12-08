---
name: shape
description: Turn what the owner wants, from one change to a whole project or a brain dump of ideas, into an agreed design, an ordered roadmap of milestones, and GitHub issues sized by behaviour, with testable acceptance criteria and a risk label for the next milestone. Use when the owner describes a feature, a product idea, a project or a change and wants it designed, planned, broken down or added to the roadmap, or when a design changes and existing issues or milestones need reworking.
disable-model-invocation: true
argument-hint: "[what you want]"
---

# Shape

The owner's approval lives here and at the milestone review. They approve what "done" means, the factory builds and proves each issue without them, and they look once at the finished milestone. So an issue's acceptance criteria matter more than any later review.

The factory can only prove what reached the criteria, and the likeliest failure is a design that passes every check and still isn't what the owner pictured. Your defaults are the cause: each one the owner lets through looks like a decision they made. So get their picture first, then make everything you invented visible.

Request: $ARGUMENTS

## Setup

If the repo has no `.factory/config`, run `bash ${CLAUDE_SKILL_DIR}/tools/setup.sh <repo>`, then fill in `.factory/check.sh` with the project's real verification command. Everything else depends on that command. Review `.factory/config` while you're there.

The trunk is the branch the factory merges work into. `bash ${CLAUDE_SKILL_DIR}/../work-issue/tools/trunk.sh` prints its name, `<trunk>` below.

## Workflow

The request can be anything from one small change to a whole project or a brain dump of ideas in no order. Sorting it is your job. Every design gets the purpose chain of step 3, from a one-line fix to a new product. A small, clear change skips the design conversation, steps 4 and 5, but not the chain. Say that you skip them, and list your assumptions at step 7.

1. **Read** the docs index, `docs/README.md`, and then only the specs and ADRs the request touches. Read the roadmap, `docs/roadmap.md`, when the request is about setting goals. `DOCS_DIR`, `SPECS_DIR` and `ADRS_DIR` in `.factory/config` move these, and the paths below mean wherever they point. Read them from the open milestone branch if there is one, because it holds the newest docs. Also read `CLAUDE.md`, the code the request touches, open issues with their labels and milestones (`gh api --paginate "repos/{owner}/{repo}/issues?state=open&per_page=100" --jq '.[] | select(.pull_request | not) | {number, title, labels: [.labels[].name], milestone: .milestone.title}'`), GitHub milestones (`gh api "repos/{owner}/{repo}/milestones"`), and, if `CLAUDE.md` has a `## Lab` section, the lab's `LAB.md` and the journal of any topic the request names.

   Work on the queue issues (`factory:needs-refinement`) that the request names. A queue issue's body is the idea, or a session's working design. Play a design back instead of asking for it again. If the request names none and isn't new on its own, list the queue (`gh api --paginate "repos/{owner}/{repo}/issues?state=open&labels=factory:needs-refinement&per_page=100" --jq '.[] | select(.pull_request | not) | "#\(.number) \(.title)"'`) and take the issues that it matches. Name them in step 3's playback, so the owner can veto the choice.

   If the request affects `factory:ready` issues, remove that label now so no agent starts them, and note them in the queue issue. Until step 8, change GitHub only in these ways: that label, the queue issue, and step 6's milestone and branch.
2. **Sort the request** into separate ideas, and propose where each one goes:
   - Into a planned milestone: widen its scope in the roadmap.
   - Into a detailed milestone whose issues haven't started: edit or add issues.
   - Into a milestone being built or in review: new issues in it. Started issues never change.
   - Its own deliverable: a new roadmap milestone, placed in order.
   - A change to the plan: reorder, merge, split or cut milestones.
   - Not ready to place: a queue issue.

   Place ideas on the roadmap, and detail milestones, only when the owner's request is about setting goals. Otherwise an idea that isn't part of the request stays in the queue, and you don't ask about it.

   A lab topic marked `ready` arrives already designed: its handoff is the owner's agreed design, so play it back at step 3 rather than asking again. Its invariants become criteria, and what it judges by feel becomes `risk:high`. Its reference material can inform an issue, but never replaces the issue's criteria.

   Propose each placement in step 3's playback. A placement that's a matter of intent is a question about the purpose, and step 3 asks it.
3. **Draw out the intent.** Build the purpose chain before you ask the owner anything. A request names details, and the purpose is the reason for them, so find the purpose first. Each link of the chain comes from the link above it:
   1. **Purpose:** what the thing tests, measures or changes for its user.
   2. **Core loop:** the cycle that the user goes through.
   3. **The quantity that matters:** the one or two measures that the purpose depends on.
   4. **Invariants:** rules that must always hold for the purpose to hold.
   5. **Parameters:** values derived from the invariants, each with its derivation. A parameter with no derivation is a question.
   6. **Features:** each one judged against the purpose. It serves the purpose, is adjacent to it, is neutral, or contradicts it. An adjacent feature is the owner's decision. A feature that serves no purpose is a candidate to cut.

   Leave out a link that adds nothing to the design.
   - **Research first.** Build the chain from the spec's Core, the ADRs, the code, closed issues and the history. Treat the owner's words as the source of truth for what they asked. Note the source of each link: a doc that you quote, a file that you name, or a guess that you mark `(agent)`. What a doc or a file settles is never a guess or an assumption, wherever you list it: state it as settled, with its source.
   - **If the area's spec has no Core,** draft a single Core from what the code and the docs say. Name the files and docs that it comes from, and play it back with the chain. Ask the owner to approve it or correct it. Once they approve it, step 6 records it in the spec.
   - **Play the chain back** as a hypothesis, in two parts, in this order. First the guesses: only the items that you mark `(agent)`, because they are the questions. An item that rests on a doc or a file never stands here, even if it adds a guess. Then the items that a doc or a file settles, from the purpose down. Each item of the playback ends with its source in parentheses: the doc that it quotes, the file that it names, or `(agent)`. Every item has one: a summary, a cost, a conclusion and a gap too. Your own judgment, such as that a feature serves the purpose or that you offer no bigger version, is a guess: mark it `(agent)`, and put it in the first part. A gap names the file that you read, such as "the spec gives the limit with no derivation (`<the spec's path>`)". "No doc says" names nothing. An item with no doc or file behind it is a guess, even if the request supports it, as it supports the change itself. Mark it `(agent)`, and put it in the first part. Before you send the reply, check each item of the second part: one with no doc or file in its parentheses moves to the first part. Put no item of the chain after the second part. Give the playback in the reply itself, even when you also record it in an issue. Invite the owner to correct any guess that is wrong, as a statement, not as a question. The playback of a small change with no open question is one line, and that one line replaces both parts: `This serves <a Core line> (<its source>). It keeps <an invariant> (<its source>).` When the repo settles a detail that the change needs, such as a bound or a default, the line states it as settled, with its source.
   - **Ask one question at a time,** from the highest link that isn't settled. A reply asks at most one question, after the playback, and ends with it. It asks nothing else, not even a second question about the same link. Don't ask about a link until the link above it is settled. Ask only what the intent, the repo and good practice can't answer. One principle decides the rest: look downstream from the intent, bring in good practice, and build in a way that later agent sessions can build on. A question that this principle answers doesn't reach the owner.
   - **Each question names its link,** and says why the intent, the repo and good practice don't settle it. It asks the owner to recognise, not to recall. It offers two versions to choose between, or one real scenario. Each version is complete, so that a choice answers it: for a value, such as a number, each version gives the value. The question offers only that choice: no open option, such as "or another number?", and no follow-up, such as "if so, which one?". Each version rests on the repo or the request, as a guess does. A parameter with no derivation is a question: offer two values for it, or one real scenario. Only a link that the code and the docs support in one version, such as a drafted Core, isn't a question. Play that version back as a guess for the owner to approve or correct, and don't invent a second. Or it asks: "If this does everything here and misses the point, what was the point?"
   - **Offer the more ambitious version** once the chain is settled, for every request, from a one-line fix to a new product. First state the request as scoped: what it asks for, and no more. Then judge, from the chain, whether a more ambitious version would serve the purpose better: a bigger outcome, the same outcome built deeper, or both. For a bug, it can be an analysis of the root cause that leads to a refactor. The aim is the version that serves the purpose best, not the biggest one.
     - **If one does,** state it after the scoped version, and mark it `(agent)`. Name the link of the chain that it serves, and say how it serves that link better than the scoped version does. List the checks that it would need: the criteria that would prove it. Then ask the owner to choose one version, or something between, and wait for the answer. How ambitious the work is belongs to the owner, even when they leave the details to you, so don't choose for them. Design and record only the version that they choose.
     - **If the scoped change already serves the purpose,** say so in one line, and offer no other version.
   - **Record each question** in the queue issue, under `## Questions`, with the link that it is about and the owner's answer.

   The queue issue's body holds the chain and, from step 4, the working design. Then a later session can continue from it, even a cloud session that starts from a fresh clone. The owner can also read it in the GitHub app. If the request named no queue issue, create one, unless it's a small, clear change with no question. Give it no milestone and no `factory:ready` label, so no builder takes it:

   ```bash
   gh api "repos/{owner}/{repo}/labels" -f name=factory:needs-refinement -f color=5319E7 -f description="Waiting for /shape: not for builders" >/dev/null 2>&1 || true
   gh api "repos/{owner}/{repo}/issues" -f title="Design: <topic>" -f 'labels[]=factory:needs-refinement' -F body=@- --jq .number <<'EOF'
   <design>
   EOF
   ```

   Each time the chain or the design changes, replace the body. The body comes from standard input, so no file lands in the clone:

   ```bash
   gh api -X PATCH "repos/{owner}/{repo}/issues/<queue issue number>" -F body=@- >/dev/null <<'EOF'
   <design>
   EOF
   ```
4. **Design with the owner** whatever changes behaviour, from the chain down. Keep the working design in the queue issue's body, below the chain. Ideas that only add a line to a planned milestone's scope need no design yet: list them as assumptions.
   - **Play it back** as a short walkthrough, or as diagrams when the work has more than a couple of states, branches or actors. Mark everything you invented.
   - **Sort each open decision.** For taste or intent, ask as step 3 says. For anything cheap to change, decide and list it as an assumption the owner can veto. Look up anything the repo can answer.
   - **Step through it.** Trace real scenarios with the owner, failure paths included, stopping at each mark. Revise in place until no marks remain.
   - **If a question can't be settled on paper,** because it depends on feel or on how systems behave together, end the design there and suggest `/lab <topic>`. The owner runs `/shape` again with the topic's handoff. If the owner doesn't want a lab, the design's one issue is a small `risk:high` prototype instead, and they run `/shape` again after trying it.
5. **Agree the design (gate 1).**
   - Ask: "Every criterion passes and you're still disappointed. Why?" Turn the answers into criteria or `risk:high` flags, or return to step 4.
   - Check the design against `factory:in-progress` and `factory:review` issues, because `verify-pr` reads the docs too. Raise any conflict using [Changing existing issues](#changing-existing-issues).
   - Invoke the `ste` skill on the changes to the docs, roadmap included, because a long design session leaves shorthand that only you can read. Then show them to the owner and wait for their agreement.
6. **Record it** in the docs, and keep them short. Start each new file from the templates in `${CLAUDE_SKILL_DIR}/templates/`:
   - **Specs** (`docs/specs/<area>.md`): edit the spec of each area the design changes, or add one. Its **Intent** starts with a **Core**: one or two sentences, with the quantity that matters. It quotes nobody, because a quote isn't a distillation of what the owner meant. It says what must be true and what would feel wrong, in words the owner approved.
   - **ADRs** (`docs/adrs/NNNN-<slug>.md`): one for each decision, including decisions against things, with the options rejected. Number it after the last one. Don't edit a merged ADR except its status: a changed decision is a new ADR, and the old one's status becomes "Superseded by NNNN".
   - **Diagrams:** in the spec, only those worth correcting if the code changed.
   - **The index** (`docs/README.md`): a line for each new spec or ADR.
   - **The roadmap:** see [Roadmap](#roadmap).

   Commit the docs to `milestone-<M>`, the branch of the milestone the design goes into. `<M>` is the GitHub milestone's number. A milestone that this design places or details may have no GitHub milestone yet. Then create it now, with the roadmap entry's exact title (the command is in step 8). If its branch doesn't exist yet, create it from the trunk: `git push origin origin/<trunk>:refs/heads/milestone-<M>`. If the design's issues won't be in a milestone, push the docs to a branch `docs-<queue issue number>` instead. Cut it from the trunk, and open a PR into the trunk for the owner. Never push to the trunk. The owner reviews the docs with the code in the milestone PR, and only that PR brings them to the trunk.

   If the design came from a lab topic, set its status to `handed off` in its journal and in `LAB.md`, and commit that in the lab. Close the queue issue with `gh api -X PATCH "repos/{owner}/{repo}/issues/<queue issue number>" -f state=closed -f state_reason=completed >/dev/null`.
7. **Split into issues and agree the changeset (gate 2).**
   - **Detail the next milestone** only when the owner's request is about setting goals, and only if it has no GitHub milestone yet and every milestone before it is merged to the trunk or open for review. Detail no further ahead: later milestones change as earlier ones are reviewed.
   - Give each issue a `## Docs` section that names the specs and ADRs it builds on, so the builder and the verifier read only those.
   - **Size each issue by behaviour.** An issue is one change that a user or a caller could notice, with as many criteria as it needs. It leaves the product working. Never make an issue of a layer, such as the data model, the storage, the tests or the docs. Each layer goes into the issue whose behaviour needs it. Never split a behaviour to fit a number of lines. The gate doesn't count the locked tests. A PR over `MAX_LINES` only goes to the owner, or the gate flags it in a milestone. Every transition and branch in the design must map to a criterion or an out-of-scope line. If `PARALLEL` in `.factory/config` or `FACTORY_PARALLEL` in the environment is above 1, fill in each issue's **Touches** so independent issues can be built together.
   - Give an issue that changes only prose, such as a skill's text, the label `factory:no-lock`. Its criteria are evals and human checks, never tests that find a phrase (see [Acceptance criteria](#acceptance-criteria)), and its builder makes no lock. Its PR may change only Markdown files and files in `EVALS_DIR`, so an issue that also changes code or a script keeps locked tests for that, and its prose criteria are still evals or human checks.
   - **Look for locked tests that the change breaks.** Before you show the changeset, read the tests in `ACCEPTANCE_DIR` on the branch that each issue will build on, and find any that expect a behaviour that the issue changes. A builder can't change a locked test. So name each one in the issue, under `## Locked tests`, and in the changeset, and tell the owner that they must change or retire it, in a PR into the trunk, before the issue starts. Offer to prepare that PR, but leave its merge to the owner, even after they approve the changeset: they check the list, and the PR goes round the gate. Don't change the test in the issue's work.
   - Show the owner one changeset: roadmap edits, the description of any milestone being detailed, and each issue as keep, edit, replace, close or new, with its criteria, its risk label and any `factory:no-lock` label, and before and after criteria for each edit. Invoke the `ste` skill on it first, strict for the criteria: the owner approves these words, and a builder who saw none of this turns them into tests. Adjust it. Change nothing until they agree.
8. **Apply it.**
   - Close any GitHub milestone whose branch has merged into the trunk (`gh api -X PATCH "repos/{owner}/{repo}/milestones/<M>" -f state=closed`).
   - For a milestone being detailed, create the GitHub milestone with the roadmap entry's exact title, unless step 6 already did. Don't create its branch here. Step 6 did if the docs needed it. Otherwise `run-milestone` cuts it from the trunk when building starts, so it's never stale.

     ```bash
     gh api "repos/{owner}/{repo}/milestones" -f title="<title>" -f description="<done when>" --jq .number
     ```

   - If a milestone's branch already exists, merge the trunk into it so it's current: `git switch milestone-<M> && git pull && git merge origin/<trunk> && git push`.
   - In dependency order, create issues with `gh api "repos/{owner}/{repo}/issues" -f title="<issue title>" -F body=@<file> -F milestone=<M> -f 'labels[]=factory:ready' -f 'labels[]=risk:<level>'`, and `-f 'labels[]=factory:no-lock'` for an issue that changes only prose. Update with `gh api -X PATCH "repos/{owner}/{repo}/issues/<N>" -F body=@<file>`, then restore `factory:ready` and correct the risk label if it changed.
   - If a milestone is ready to build, tell the owner to start it with `/loop /run-milestone <M>`.

## Roadmap

`docs/roadmap.md` holds the milestones already placed, as an ordered list. Milestones are built one at a time, in this order. It changes only on a milestone branch, through the milestone PR. Ideas not yet placed wait in the queue, as `factory:needs-refinement` issues, until the owner sets goals.

```markdown
## Roadmap
1. **Core flow**: done when a new user can sign up and create their first project.
   Scope: sign-up, email confirmation, one project type. Not: teams, billing.
2. **Progression**: done when ...
```

An entry is linked to its GitHub milestone by its exact title. Its status comes from GitHub, so don't write it here: planned (no GitHub milestone), detailed (milestone, no branch), building (branch), in review (open milestone PR), done (milestone closed).

## Changing existing issues

Change the design first, then compare it with the open issues. A milestone that hasn't been detailed is just roadmap text, so change it freely. An issue has started if it's `factory:in-progress` or `factory:review`, has an open PR, or has a lock tag (`git ls-remote origin "refs/tags/acceptance/<N>"`). `factory:needs-human` alone doesn't tell you: the merge gate adds it to finished PRs too.

- **Not started:** edit it in place. Keeping the number keeps `Depends on` links working.
- **Not started, but split, merged or dropped:** create any replacements first, comment `gh api "repos/{owner}/{repo}/issues/<N>/comments" -f body="Replaced by #<M>"` and close it with `gh api -X PATCH "repos/{owner}/{repo}/issues/<N>" -f state=closed`, and fix the issues that depend on it.
- **Started:** change nothing, and ask the owner. They can let it finish and add a follow-up issue, or abandon it: close the PR and the issue, and create a replacement. Reusing the number won't work, because the tests are locked to it. Editing the criteria won't either, because the verifier would judge the PR against criteria it wasn't built to.
- **Closed:** leave it. Any change is a new issue.

## Diagrams

Show behaviour, not architecture, because that's what the owner will want to correct. Use one or two diagrams, one per concern:

- Modes or lifecycles: state diagram.
- Multi-step journeys: flowchart.
- Several parts interacting: sequence diagram.
- Screens and layout: ASCII wireframe.
- Stored data: entity diagram.

Sketch in ASCII during the conversation, because a terminal shows Mermaid as source. Use Mermaid in the queue issue and the specs. Mark gaps and inventions with `?`. A transition with no event or a state with no way out is a question for the owner. If the session can publish a private page the owner can comment on, offer that for a complex design, but don't depend on it.

## Issue format

```markdown
## Goal
One or two sentences: what changes for the user, and why.

## Acceptance criteria
- [ ] Given <state>, when <action>, then <observable result>.

## Out of scope
What this issue doesn't do.

## Depends on
#12, or "none".

## Docs
The specs and ADRs this issue builds on, by path, such as `docs/specs/<area>.md` and `docs/adrs/NNNN-<slug>.md`.

## Touches
Only when `PARALLEL` in `.factory/config` or `FACTORY_PARALLEL` in the environment is above 1: the paths or globs this issue will likely change.

## Locked tests
Only when a locked test expects a behaviour that this issue changes: each test's path, and what the owner must change or retire in it before the issue starts.
```

`run-milestone` builds issues together only when their **Touches** don't overlap, so include shared files that every change of this kind edits, such as a project file, a route table or a registry. A wrong guess costs a rebuild, not a bad merge. Leave the section out when you can't predict it, and the issue is built on its own.

## Acceptance criteria

An agent will turn each criterion into a test without seeing how the code gets written. So each one must be observable from outside and pass or fail without opinion.

- Good: "When the user submits the sign-up form with an empty email, an error shows beside the field and no account is created."
- Too vague: "The form handles bad input properly."
- Too implementation-specific: "`SignupForm.Submit()` calls `EmailValidator.Check()`."

Include failure and boundary cases. If a criterion can't be tested automatically, say how a person would judge it, and label the issue `risk:high`.

A criterion about what prose makes an agent do, such as what a skill's text makes it ask, run or refuse, is an eval or a human check. A test that finds a phrase in the prose proves only that the phrase is there, so no criterion about prose asks whether a file contains a word or a phrase. A text test pins only an interface: text that a tool reads, such as a line prefix or a label name.

- **Eval:** "Eval `<skill>/<scenario>`: given <state>, when <the skill runs>, then the agent <does or doesn't do something>." A runner runs the skill on the scenario, without a person, several times, and a second model grades what the agent did. So the result must show in what the agent says, asks, runs or changes. Example: "Eval `deploy/confirms-production`: given a request to deploy to production, when `/deploy` runs, then the agent asks the owner to confirm before it runs the deploy command."
- **Human check:** "Human check: the owner <does something> and sees <result>." The verifier can't pass it, and lists it for the owner. Use it for what depends on taste or feel, and label the issue `risk:high`.

A verifier can't prove a criterion that must hold for every possible input, such as every shell command or every file name. So such a criterion names the inputs it covers, and the rest go under Out of scope. Give a list, or a class with its edges, such as "names with spaces, quotes or a leading dash". Then the builder doesn't guess, and the verifier doesn't probe forever.

A criterion can state a property, a budget or a comparison, not only an example:

- **Property:** "Property, seed <number>: for every <input> in <class>, <rule> holds. Its edges: <edges>." The locked test generates inputs from the class with that fixed seed. So each run checks the same inputs, and a failure repeats. The test also covers each edge.
- **Budget:** "Budget: <measure> on <fixture> is at most <number>." The lock holds the fixture and the measurement with the tests.
- **Differential:** "The output equals <reference> on <corpus>." The test runs both and compares them.

An invariant of the purpose chain can hold for a class of input, such as every file or every amount. Such an invariant becomes a property criterion. If it limits a measure, such as a time or a size, it becomes a budget criterion. Examples alone check only the inputs that they name. A property names its class with the class's edges, and a fixed seed. Edges are values such as the empty input, the smallest and the largest value, and the largest input.

## Risk labels

In a milestone, every passing PR merges into the milestone branch, and `risk:high` work is flagged for the owner at the milestone review. Outside one, the label decides whether a PR may merge into the trunk without the owner.

- **`risk:low`**: a mistake is cheap and quick to undo, and tests can fully prove the result.
- **`risk:high`**: anything else. That includes architecture, stored data formats, security, money, public interfaces, and anything judged by feel or taste.

When unsure, choose `risk:high`.
