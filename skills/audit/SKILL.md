---
name: audit
description: Read a skill's text lazily, against the standards for editing skills, in one cheap call to a small model, and list the traps in it, such as an escape hatch or a hedged duty. With a lazy-reading case, also check that a reader that keeps to the letter of the text does what the case's criterion says. Use when a change to a skill's text needs proof, before a PR that changes a skill and when verifying one.
argument-hint: "[--case <case file>] <file>[:<from>-<to>]..."
---

# Audit

`standards.md` beside this file holds the standards for editing skills. A trap is a place in a skill's text that breaks one of them. `tools/audit.sh` gives the text and the standards to a small model, in one call with no tools, and prints the traps that it finds.

## When to run it

Audit a change to a skill's text before it goes to review, and when you review it. Run from the root of the checkout that holds the change:

1. Run `audit.sh` once on each part of each Markdown file under `skills/` that the change adds or changes, all parts in one run.
2. For each skill whose text the change changes, run `audit.sh` again with each case in `<EVALS_DIR>/<skill>/` of the checkout, one run for each case, on that skill's changed parts. `EVALS_DIR` is a setting in `.factory/config`, `evals` by default. The cases include the ones that the change adds.

```bash
bash ${CLAUDE_SKILL_DIR}/tools/audit.sh <file>[:<from>-<to>]...
bash ${CLAUDE_SKILL_DIR}/tools/audit.sh --case <case file> <file>[:<from>-<to>]...
```

- `<from>-<to>` sends only those lines of the file, counted from 1. Give the range of each changed part, with the lines around it that it needs to make sense.
- `--case <case file>` also sends a lazy-reading case: a file with a `## State` section and a `## Criterion` section. The criterion says what a reader that keeps to the letter of the text does in that state. Run the audit once for each case.
- `FACTORY_AUDIT_MODEL` in the environment names the model. It is Haiku when it is unset.

Run it once on a version of the text, for each case. A second run on the same text is not a second opinion: take the first answer. After you change the text, run it again.

## How to read the output

- `audit: none`, exit 0: the reader found no trap.
- `audit: finding <file>:<line>: "<the exact words>": <why>`, exit 1: one line for each trap. `<line>` counts in the whole file. The words are in the text, so find them there and read the reason.
- Exit 2: an error, with the reason on standard error, such as a file or a range that doesn't exist, a case file without its sections, no `claude` on `PATH`, a `claude` that failed, or an answer that the script can't read. There is no result. Give the error to the person or the step that asked for the audit.

Each finding stands until the standard that it names shows that the quoted words don't break it. Fix the text for each finding that stands. For each finding that you judge false, quote the finding and give the reason where the change is reviewed, so the reviewer judges it too.
