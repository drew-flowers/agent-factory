# 0025. Keep only interface comments and ADR pointers in the factory's scripts

## Context

The owner: "No comments in code. No unsolicited markdown. We don't want justification for agents doing the wrong thing. We also don't want to turn every small correction into hard rules. Comments are better off being deterministic rules or, if truly necessary, point to ADRs."

The factory's scripts and workflows held about 360 comments. Many stated a rule that nothing checked. Others repeated the reasons for a decision that an ADR already records.

## Decision

- In the factory's scripts, templates, hooks and workflows, each comment becomes one of three kinds:
  - **A rule** becomes a check, such as a ban or a test, and the comment goes.
  - **A decision** becomes one line that names its ADR.
  - **An interface** stays: what a script or a function takes, does and returns.
- A rule of this repo, `.factory/rules/comments.sh`, refuses any other whole-line comment in those files. It allows these comments:
  - the block at the top of a file.
  - the block directly above a function.
  - a line that names an ADR.
  - a line that `SUPPRESSIONS` matches.

The owner chose the three kinds ("exactly the result I was looking for"), the files ("Scripts and workflows") and a check that refuses. The rule's details are the agent's.

## Options rejected

- **The tests too:** the tests hold about 1,700 comments. The owner chose the product's files only.
- **The gate flags a new comment, and nothing refuses it:** the owner chose a check that refuses.
- **A cleanup with no check:** the comments would come back.
- **Comments after code on the same line:** finding them needs a shell parser, because `#` also appears in strings and in `$#`.

## Consequences

- The reasons for a decision live in one place, its ADR.
- A builder that wants to explain code must name an ADR, write an interface, or add a check.
- `skills/ste/tools/ste-lint.py` comes from the `ste` upstream, and keeps its comments.

## Status

Accepted. ADR 0034 removes ADR pointers from shipped files.
