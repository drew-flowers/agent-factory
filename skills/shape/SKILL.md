---
name: shape
description: Turn what the owner says they want into small GitHub issues with testable acceptance criteria and a risk label, ready for an agent to build. Use when the owner describes a feature, a product idea or a change and wants it planned, broken down or added to the backlog.
disable-model-invocation: true
argument-hint: "[what you want]"
---

# Shape

The owner's approval lives here. They approve what "done" means, and the factory proves it, so an issue's acceptance criteria matter more than any later review.

Request: $ARGUMENTS

## Setup

If the repo has no `.factory/config`, run `bash ${CLAUDE_SKILL_DIR}/tools/setup.sh <repo>`, then fill in `.factory/check.sh` with the project's real verification command. Everything else depends on that command. Review `.factory/config` while you're there.

## Workflow

1. **Read** `SPEC.md` if it exists, `CLAUDE.md`, and open issues (`gh issue list`).
2. **Interview.** Ask only what you can't work out and what would change the result: behaviour, edge cases, what's out of scope. Ask a few at a time. Offer a recommendation rather than a blank question.
3. **Update `SPEC.md`** with what the product is and what was decided, including decisions against things. Keep it short. It's the owner's document, so show them the changes.
4. **Split into issues.** Each one should fit a single PR within `MAX_LINES` and leave the product working. Prefer slices a user could notice over technical layers.
5. **Show the owner the list** with each issue's criteria and risk label, and adjust it. Create nothing until they agree.
6. **Create the issues** with `gh issue create --label factory:ready --label risk:<level>`, in dependency order.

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

The label decides whether a PR may merge without the owner.

- **`risk:low`**: a mistake is cheap and quick to undo, and tests can fully prove the result.
- **`risk:high`**: anything else. That includes architecture, stored data formats, security, money, public interfaces, and anything judged by feel or taste.

When unsure, choose `risk:high`.
