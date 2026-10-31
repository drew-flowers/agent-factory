---
name: shape
description: Turn what the owner wants into an agreed design and a milestone of small GitHub issues with testable acceptance criteria and a risk label, ready for agents to build. Use when the owner describes a feature, a product idea or a change and wants it designed, broken down or added to the backlog, or when a design changes and existing issues need reworking.
disable-model-invocation: true
argument-hint: "[what you want]"
---

# Shape

The owner's approval lives here and at the milestone review. They approve what "done" means, the factory builds and proves each issue without them, and they look once at the finished milestone. So an issue's acceptance criteria matter more than any later review.

The factory can only prove what reached the criteria, and the likeliest failure is a design that passes every check and still isn't what the owner pictured. Your defaults are the cause: each one the owner lets through looks like a decision they made. So get their picture first, then make everything you invented visible.

Request: $ARGUMENTS

## Setup

If the repo has no `.factory/config`, run `bash ${CLAUDE_SKILL_DIR}/tools/setup.sh <repo>`, then fill in `.factory/check.sh` with the project's real verification command. Everything else depends on that command. Review `.factory/config` while you're there.

## Workflow

If the request is small and clear, skip steps 2 to 4 and say so, and list your assumptions at step 6.

1. **Read** `SPEC.md` if it exists, `CLAUDE.md`, the code the request touches, `.factory/design-draft.md` if a session left one, and open issues with their labels and milestones (`gh issue list --json number,title,labels,milestone`), and the `## For /shape` requests in any open milestone PR. If the request affects `factory:ready` issues, remove that label now so no agent starts them, and note them in the draft. This is the only write to GitHub before step 7.
2. **Fill the gaps.** Treat the owner's request as the source of truth. Ask only for what it leaves out, recommending nothing yet: usually how they picture using the finished thing, and what would disappoint them.
3. **Design with the owner,** keeping the working design in `.factory/design-draft.md` so it can resume in a later session. Don't commit that file.
   - **Play it back** as a short walkthrough, or as diagrams when the work has more than a couple of states, branches or actors. Mark everything you invented.
   - **Sort each open decision.** For taste or intent, ask, with no recommendation or with two truly different options. For anything cheap to change, decide and list it as an assumption the owner can veto. Look up anything the repo can answer.
   - **Step through it.** Trace real scenarios with the owner, failure paths included, stopping at each mark. Revise in place until no marks remain.
   - **If feel can't be settled on paper,** end the design there. Its one issue is a small `risk:high` prototype, and the owner runs `/shape` again after trying it.
4. **Agree the design (gate 1).**
   - Ask: "Every criterion passes and you're still disappointed. Why?" Turn the answers into criteria or `risk:high` flags, or return to step 3.
   - Check the design against `factory:in-progress` and `factory:review` issues, because `verify-pr` reads `SPEC.md` too. Raise any conflict using [Changing existing issues](#changing-existing-issues).
   - Show the owner the changes to `SPEC.md`, and wait for their agreement.
5. **Record it.** Update `SPEC.md` and keep it short:
   - **Intent:** the owner's words quoted, unedited, including what must be true and what would feel wrong.
   - **Decisions:** what was decided, including decisions against things.
   - **Diagrams:** only those worth correcting if the code changed.

   Delete the draft, then commit and push `SPEC.md` to `main`, because `work-issue` branches from there. If `main` refuses direct pushes, open a PR and wait for it to merge before step 7.
6. **Split into issues and agree them (gate 2).** Group them into a milestone: a deliverable the owner will want to look at, with a "done when" description of what they'll be able to see or do and how to try it. Requests from a milestone review go in as new issues in that same milestone. Each issue should fit a single PR within `MAX_LINES` and leave the product working. Prefer slices a user could notice over technical layers. Every transition and branch in the design must map to a criterion or an out-of-scope line. Show the owner the milestone's description and each issue's criteria and risk label, or a changeset if issues already exist: keep, edit, replace, close or new, with before and after criteria for each edit. Adjust it. Change nothing until they agree.
7. **Apply it.**
   - For a new milestone, create it and its branch from `main`:

     ```bash
     gh api "repos/{owner}/{repo}/milestones" -f title="<title>" -f description="<done when>" --jq .number
     git fetch origin main && git push origin origin/main:refs/heads/milestone-<M>
     ```

   - For an existing milestone, merge `main` into its branch so agents and the verifier read the new `SPEC.md`: `git switch milestone-<M> && git pull && git merge origin/main && git push`.

   - In dependency order, create issues with `gh issue create --milestone "<title>" --label factory:ready --label risk:<level>`. Update with `gh issue edit <N> --body-file <file>`, then restore `factory:ready` and correct the risk label if it changed.
   - Tell the owner to start it with `/loop /run-milestone <M>`.

## Changing existing issues

Change the design first, then compare it with the open issues. An issue has started if it's `factory:in-progress` or `factory:review`, has an open PR, or has an acceptance tag (`git ls-remote --tags origin "acceptance/<N>"`). `factory:needs-human` alone doesn't tell you: the merge gate adds it to finished PRs too.

- **Not started:** edit it in place. Keeping the number keeps `Depends on` links working.
- **Not started, but split, merged or dropped:** create any replacements first, close it with `gh issue close <N> --comment "Replaced by #<M>"`, and fix the issues that depend on it.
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
```

## Acceptance criteria

An agent will turn each criterion into a test without seeing how the code gets written. So each one must be observable from outside and pass or fail without opinion.

- Good: "When the player's health reaches 0, the game-over screen shows within one frame."
- Too vague: "The game handles death properly."
- Too implementation-specific: "`Player.Die()` calls `GameManager.End()`."

Include failure and boundary cases. If a criterion can't be tested automatically, say how a person would judge it, and label the issue `risk:high`.

## Risk labels

In a milestone, every passing PR merges into the milestone branch, and `risk:high` work is flagged for the owner at the milestone review. Outside one, the label decides whether a PR may merge into `main` without the owner.

- **`risk:low`**: a mistake is cheap and quick to undo, and tests can fully prove the result.
- **`risk:high`**: anything else. That includes architecture, stored data formats, security, money, public interfaces, and anything judged by feel or taste.

When unsure, choose `risk:high`.
