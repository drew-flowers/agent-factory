---
name: shape
description: Turn what the owner wants, from one change to a whole project or a brain dump of ideas, into an agreed design, an ordered roadmap of milestones, and small GitHub issues with testable acceptance criteria and a risk label for the next milestone. Use when the owner describes a feature, a product idea, a project or a change and wants it designed, planned, broken down or added to the roadmap, or when a design changes and existing issues or milestones need reworking.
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

The request can be anything from one small change to a whole project or a brain dump of ideas in no order. Sorting it is your job. If it's small and clear, skip steps 3 and 4 and say so, and list your assumptions at step 6.

1. **Read** `SPEC.md` if it exists (its [Roadmap](#roadmap) above all), `CLAUDE.md`, the code the request touches, the draft issue if a session left one (`gh api "repos/{owner}/{repo}/issues?state=open&labels=factory:draft" --jq '.[] | "#\(.number) \(.title)"'`), open issues with their labels and milestones (`gh api --paginate "repos/{owner}/{repo}/issues?state=open&per_page=100" --jq '.[] | select(.pull_request | not) | {number, title, labels: [.labels[].name], milestone: .milestone.title}'`), GitHub milestones (`gh api "repos/{owner}/{repo}/milestones"`), the `## For /shape` requests in any open milestone PR, and, if `CLAUDE.md` has a `## Lab` section, the lab's `LAB.md` and the journal of any topic the request names. If a draft issue is open, continue from it: its body is the working design, so play it back instead of asking for the design again. If more than one is open, ask the owner which one to continue. If the request affects `factory:ready` issues, remove that label now so no agent starts them, and note them in the draft. Until step 7, change GitHub only in these two ways: that label, and the draft issue.
2. **Sort the request** into separate ideas, and propose where each one goes:
   - Into a planned milestone: widen its scope in the roadmap.
   - Into a detailed milestone whose issues haven't started: edit or add issues.
   - Into a milestone being built or in review: new issues in it. Started issues never change.
   - Its own deliverable: a new roadmap milestone, placed in order.
   - A change to the plan: reorder, merge, split or cut milestones.
   - Not ready to place: the roadmap's **Later** list.

   A lab topic marked `ready` arrives already designed: its handoff is the owner's agreed design, so play it back at step 3 rather than asking again. Its invariants become criteria, and what it judges by feel becomes `risk:high`. Its reference material can inform an issue, but never replaces the issue's criteria.

   Then fill the gaps. Treat the owner's words as the source of truth, and ask only for what they leave out, recommending nothing yet: usually how they picture using the finished thing, and what would disappoint them. Ask about any placement that's a matter of intent.
3. **Design with the owner** whatever changes behaviour. Keep the working design in the body of a draft issue, so that a later session can continue from it, even a cloud session that starts from a fresh clone, and the owner can read it in the GitHub app. Create the draft once, with no milestone and no `factory:ready` label, so no builder takes it:

   ```bash
   gh api "repos/{owner}/{repo}/labels" -f name=factory:draft -f color=5319E7 -f description="/shape's working design: not for builders" >/dev/null 2>&1 || true
   gh api "repos/{owner}/{repo}/issues" -f title="Draft: <topic>" -f 'labels[]=factory:draft' -F body=@- --jq .number <<'EOF'
   <design>
   EOF
   ```

   Each time the design changes, replace the body. The body comes from standard input, so no file lands in the clone:

   ```bash
   gh api -X PATCH "repos/{owner}/{repo}/issues/<draft number>" -F body=@- >/dev/null <<'EOF'
   <design>
   EOF
   ```

   Ideas that only add a line to a planned milestone's scope need no design yet: list them as assumptions.
   - **Play it back** as a short walkthrough, or as diagrams when the work has more than a couple of states, branches or actors. Mark everything you invented.
   - **Sort each open decision.** For taste or intent, ask, with no recommendation or with two truly different options. For anything cheap to change, decide and list it as an assumption the owner can veto. Look up anything the repo can answer.
   - **Step through it.** Trace real scenarios with the owner, failure paths included, stopping at each mark. Revise in place until no marks remain.
   - **If a question can't be settled on paper,** because it depends on feel or on how systems behave together, end the design there and suggest `/lab <topic>`. The owner runs `/shape` again with the topic's handoff. If the owner doesn't want a lab, the design's one issue is a small `risk:high` prototype instead, and they run `/shape` again after trying it.
4. **Agree the design (gate 1).**
   - Ask: "Every criterion passes and you're still disappointed. Why?" Turn the answers into criteria or `risk:high` flags, or return to step 3.
   - Check the design against `factory:in-progress` and `factory:review` issues, because `verify-pr` reads `SPEC.md` too. Raise any conflict using [Changing existing issues](#changing-existing-issues).
   - Invoke the `ste` skill on the changes to `SPEC.md`, roadmap included, because a long design session leaves shorthand that only you can read. Then show them to the owner and wait for their agreement.
5. **Record it.** Update `SPEC.md` and keep it short:
   - **Intent:** the owner's words quoted, unedited, including what must be true and what would feel wrong.
   - **Decisions:** what was decided, including decisions against things.
   - **Diagrams:** only those worth correcting if the code changed.
   - **Roadmap:** see [Roadmap](#roadmap).

   If the design came from a lab topic, set its status to `handed off` in its journal and in `LAB.md`, and commit that in the lab. If there is a draft issue, close it with `gh api -X PATCH "repos/{owner}/{repo}/issues/<draft number>" -f state=closed -f state_reason=completed >/dev/null`, then commit and push `SPEC.md` to the trunk, because milestone branches start from there. If the trunk refuses direct pushes, open a PR and wait for it to merge before step 7.
6. **Split into issues and agree the changeset (gate 2).**
   - **Detail the next milestone** if it has no GitHub milestone yet and every milestone before it is merged to the trunk or open for review. Offer this even when the request was about something else, so the owner never has to ask. Detail no further ahead: later milestones change as earlier ones are reviewed.
   - Each issue should fit a single PR within `MAX_LINES` and leave the product working. Prefer slices a user could notice over technical layers. Every transition and branch in the design must map to a criterion or an out-of-scope line. If `PARALLEL` is above 1, fill in each issue's **Touches** so independent issues can be built together.
   - Show the owner one changeset: roadmap edits, the description of any milestone being detailed, and each issue as keep, edit, replace, close or new, with its criteria and risk label, and before and after criteria for each edit. Invoke the `ste` skill on it first, strict for the criteria: the owner approves these words, and a builder who saw none of this turns them into tests. Adjust it. Change nothing until they agree.
7. **Apply it.**
   - Close any GitHub milestone whose branch has merged into the trunk (`gh api -X PATCH "repos/{owner}/{repo}/milestones/<M>" -f state=closed`).
   - For a milestone being detailed, create the GitHub milestone with the roadmap entry's exact title. Don't create its branch: `run-milestone` cuts it from the trunk when building starts, so it's never stale.

     ```bash
     gh api "repos/{owner}/{repo}/milestones" -f title="<title>" -f description="<done when>" --jq .number
     ```

   - If a milestone's branch already exists, merge the trunk into it so agents and the verifier read the new `SPEC.md`: `git switch milestone-<M> && git pull && git merge origin/<trunk> && git push`.
   - In dependency order, create issues with `gh api "repos/{owner}/{repo}/issues" -f title="<issue title>" -F body=@<file> -F milestone=<M> -f 'labels[]=factory:ready' -f 'labels[]=risk:<level>'`. Update with `gh api -X PATCH "repos/{owner}/{repo}/issues/<N>" -F body=@<file>`, then restore `factory:ready` and correct the risk label if it changed.
   - If a milestone is ready to build, tell the owner to start it with `/loop /run-milestone <M>`.

## Roadmap

A `## Roadmap` section in `SPEC.md` holds the whole plan as an ordered list of milestones. Milestones are built one at a time, in this order. Editing an entry that has no GitHub milestone costs nothing, so the owner can iterate on the plan freely before and during the build.

```markdown
## Roadmap
1. **Core flow**: done when a new user can sign up and create their first project.
   Scope: sign-up, email confirmation, one project type. Not: teams, billing.
2. **Progression**: done when ...

### Later
- Ideas not yet placed, in the owner's words.
```

An entry is linked to its GitHub milestone by its exact title. Its status comes from GitHub, so don't write it here: planned (no GitHub milestone), detailed (milestone, no branch), building (branch), in review (open milestone PR), done (milestone closed).

## Changing existing issues

Change the design first, then compare it with the open issues. A milestone that hasn't been detailed is just roadmap text, so change it freely. An issue has started if it's `factory:in-progress` or `factory:review`, has an open PR, or has a lock branch or a lock tag (`git ls-remote origin "refs/heads/acceptance/<N>" "refs/tags/acceptance/<N>"`). `factory:needs-human` alone doesn't tell you: the merge gate adds it to finished PRs too.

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

Sketch in ASCII during the conversation, because a terminal shows Mermaid as source. Use Mermaid in the draft and `SPEC.md`. Mark gaps and inventions with `?`. A transition with no event or a state with no way out is a question for the owner. If the session can publish a private page the owner can comment on, offer that for a complex design, but don't depend on it.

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

## Touches
Only when `.factory/config` sets `PARALLEL` above 1: the paths or globs this issue will likely change.
```

`run-milestone` builds issues together only when their **Touches** don't overlap, so include shared files that every change of this kind edits, such as a project file, a route table or a registry. A wrong guess costs a rebuild, not a bad merge. Leave the section out when you can't predict it, and the issue is built on its own.

## Acceptance criteria

An agent will turn each criterion into a test without seeing how the code gets written. So each one must be observable from outside and pass or fail without opinion.

- Good: "When the user submits the sign-up form with an empty email, an error shows beside the field and no account is created."
- Too vague: "The form handles bad input properly."
- Too implementation-specific: "`SignupForm.Submit()` calls `EmailValidator.Check()`."

Include failure and boundary cases. If a criterion can't be tested automatically, say how a person would judge it, and label the issue `risk:high`.

## Risk labels

In a milestone, every passing PR merges into the milestone branch, and `risk:high` work is flagged for the owner at the milestone review. Outside one, the label decides whether a PR may merge into the trunk without the owner.

- **`risk:low`**: a mistake is cheap and quick to undo, and tests can fully prove the result.
- **`risk:high`**: anything else. That includes architecture, stored data formats, security, money, public interfaces, and anything judged by feel or taste.

When unsure, choose `risk:high`.
