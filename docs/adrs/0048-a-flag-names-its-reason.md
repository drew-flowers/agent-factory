# 0048. Name the reason of each risk:high flag

## Context

`risk:high` includes public interfaces. In a library, almost every issue changes a public interface. In milestone 6 of a library that uses the factory, 8 of 9 issues were `risk:high`. The label alone flagged each one for the milestone review. So the flag didn't tell the owner what to review. The flags that helped named a specific thing, such as a changed module contract or new public calls.

## Decision

- `/shape` gives each `risk:high` issue a `## Risk` section, with one line for each specific thing that makes it high risk.
- The gate's flag for a `risk:high` issue quotes those lines. A `risk:high` issue with no `## Risk` section gets a flag that says it names no reason.
- `/bug` copies the broken issue's `## Risk` lines with its label, or writes its own.
- The section Flags of the milestone PR gives each reason.

The owner chose this option.

## Options rejected

- **A project setting that narrows what `risk:high` covers.** Each issue that stays high is still flagged by its label alone, and a project needs setup to get it.
- **Both.** The reasons fix the flag for every project. A setting can follow if a project still sees too many flags.

## Consequences

- Each flag tells the owner what to look at.
- What `risk:high` covers doesn't change, so a library still has many flagged issues.

## Status

Accepted.
