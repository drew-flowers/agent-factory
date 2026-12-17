---
name: audit
description: Read a skill's text lazily, against the standards for editing skills, in one cheap call to a small model, and list the traps in it, such as an escape hatch or a hedged duty. With a lazy-reading case, also check that a reader that keeps to the letter of the text does what the case's criterion says. Use when a change to a skill's text needs proof, before a PR that changes a skill and when verifying one.
argument-hint: "--base <base> [--case <case file>] <file>..."
---

# Audit

`standards.md` beside this file holds the standards for editing skills. A trap is a place in a skill's text that breaks one of them. `tools/audit.sh` gives the text and the standards to a small model, in one call with no tools, and prints the traps that it finds.

## When to run it

Audit a change to a skill's text before it goes to review, and when you review it. Run from the root of the checkout that holds the change. `<base>` is the remote ref of the branch that the change goes into, such as `origin/<branch>`.

1. Run `audit.sh --base <base>` once, on each file of `skills/**/*.md` that the change adds or changes, all files in one run. `git diff --name-only --diff-filter=d <base>...HEAD -- 'skills/*.md'` lists them.
2. For each skill whose text the change changes, run `audit.sh --base <base>` again with each case in `<EVALS_DIR>/<skill>/` of the checkout, one run for each case, on that skill's changed files. `EVALS_DIR` is a setting in `.factory/config`, `evals` by default. The cases include the ones that the change adds.

A change whose issue has the label `factory:light` changes only the words of a skill, and not what a reader of it does. It gets the run of item 1 alone: run no audit with a case.

```bash
bash ${CLAUDE_SKILL_DIR}/tools/audit.sh --base <base> <file>...
bash ${CLAUDE_SKILL_DIR}/tools/audit.sh --base <base> --case <case file> <file>...
```

- `--base <base>` audits the change from `<base>` to `HEAD`. `audit.sh` chooses the text that it sends, so give no range.
- `--case <case file>` also sends a lazy-reading case: a file with a `## State` section and a `## Criterion` section. The criterion says what a reader that keeps to the letter of the text does in that state.
- `FACTORY_AUDIT_MODEL` in the environment names the model. It is Haiku when it is unset.

Run it once on a version of the text, for each case. A second run on the same text is not a second opinion: take the first answer. After you change the text, run it again.

## How to read the output

- `audit: none`, exit 0: the reader found no trap.
- `audit: finding <file>:<line>: "<the exact words>": <why>`, exit 1: one line for each trap. `<line>` counts in the whole file. The words are in the text, so find them there and read the reason.
- Exit 2: an error, with the reason on standard error. There is no result. Give the error to the person or the step that asked for the audit.

Each finding stands until the standard that it names shows that the quoted words don't break it. Fix the text for each finding that stands. For each finding that you judge false, quote the finding and give the reason where the change is reviewed, so the reviewer judges it too.
