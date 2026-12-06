# 0023. Make a rule an executable that the check runs

## Context

The owner wants rules, not reminders: "Prevent anti-patterns by implementing rules", and "Methods that require a lot of nuance are slop-prone. Just ban them." This repo's scripts held such rules as comments, such as "A read loop, not mapfile, which macOS's bash 3.2 lacks". Nothing checked them. The milestone also needs a rule that a regex can't express: the kinds of comment that this repo allows.

## Decision

- A rule is an executable file in `.factory/rules/`. The check calls each one with the checkout, in name order.
- A rule prints `file:line: what's wrong: what to do instead` for each finding, and exits 1 if it found anything. Any other exit fails the check as a broken rule.
- The factory ships one rule, `bans.sh`, which reads a list of banned text in `.factory/bans`. Each ban names the files that it covers and the fix to print.
- A project with a linter adds a rule that calls it.

The owner chose rules over reminders, and agreed to this shape: "Looks right". The mechanics are the agent's.

## Options rejected

- **A list of regexes, with no other kind of rule:** this repo's comment rule can't be a regex, and a project's own linters wouldn't fit.
- **semgrep or ast-grep for every rule:** they read the code's structure, but their bash support is weak. Every adopter, and the macOS CI, would need to install them. This repo's bans are text.
- **Bans as plain tests in `test/`:** each project would build its own, with no common output that names the fix.

## Consequences

- `.factory/` is in `PROTECTED`, so a change to a rule or a ban goes to the owner.
- A ban matches text in strings and comments too. A test of a ban writes the banned text into a temporary file, not a tracked one.
- A rule that a project adds runs on every system the check runs on, such as macOS's bash 3.2 in this repo.

## Status

Accepted.
