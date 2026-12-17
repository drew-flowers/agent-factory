# Skill changes

How the factory proves that a change to a skill's text landed as intended. A cheap reader reads the changed text by its letter only, and looks for a way to defeat what the change is for.

## Intent

### Core

The factory proves that a change to a skill's text does what the change is for, before the merge. The proof is a lazy reading. A reader keeps to the letter of the text and does nothing more, and it must still do what the change is for. The quantity that matters: the traps in skill text that the factory finds before the merge, against the cost of finding them.

### Derived from the core

- What must always hold is a script, and a locked test proves it. The skill's text only says when to run the script. So a rule that moves to a script leaves one sentence, which says when to run it, and that sentence needs no reading of the rule.
- Skill text follows [the standards for editing skills](#the-standards-for-editing-skills). A trap is a place in the text that breaks a standard, such as an escape hatch. A lazy reader finds the traps, so text that keeps the standards has fewer findings.
- The reader is one call to a small model, Haiku by default, with no tools and no repo. It sees the text, the standards and, for a criterion, the case. One such call cost about $0.001 in the lab, against a full agent session and a grader for each run of an eval. So the reading runs on every PR that changes a skill's text, not only on an issue that changes only prose.
- The audit doesn't start an agent that acts, so it needs no fixture, no sandbox and no fake `gh`.
- No automated suite starts a real Claude session: not `.factory/check.sh`, CI or the gate. The builder and the verifier run the audit. A test of the audit puts a fake `claude` first on `PATH`.
- A PR's audit reports only the traps that the PR makes. Such a trap is in words that the PR adds or changes, or in other words that a case finds only after the change. A script finds the changed lines and the context around them. So the builder and the verifier choose no range. See [ADR 0053](../adrs/0053-a-prs-audit-reports-only-its-change.md).
- A sweep finds the old traps on purpose. It reads a whole skill, with each of its cases. A PR's audit files no queue issue for an old trap.
- The builder and the verifier each run the audit once on a version of the text, for each case. They don't run it again on the same text for a different answer. In the lab, the findings were the same in each of 3 runs. The builder runs it again after it changes the text.

### What would feel wrong

- A skill change that passes because a reader that wanted to follow it did so. The reader that matters is the lazy one.
- An instruction that a fresh reader can't follow without the history, such as a contrast with what the skill did before.
- A way out of a rule that the reader decides or brings about, such as "if you can't", "unless" or "use your judgement".
- An audit that runs in the check or in CI.

## Behaviour

### The standards for editing skills

`skills/audit/standards.md` holds the standards, in one place. The other skills name that file, and don't restate the standards. A skill's text follows these rules:

- Each instruction stands on its own. It doesn't contrast itself with what it replaced, and it doesn't say what the skill no longer does.
- No escape hatch: no condition that the reader decides or brings about, and that lets them skip or weaken a step.
- No hedged duty: no "should", "try to" or "where possible" in a rule.
- No rule written for one incident. The text states the general rule that covers the incident.
- Each rule is in one place. Another skill that needs it names that place.
- A rule that can be a script is a script.

### The audit

`skills/audit/tools/audit.sh` reads skill text lazily: `audit.sh [--base <ref>] [--case <file>] <file>[:<from>-<to>]...`.

1. It sends the standards and the text to one `claude -p` call, with no tools, no session persistence and its own system prompt. `FACTORY_AUDIT_MODEL` in the environment names the model, Haiku by default. See [ADR 0024](../adrs/0024-run-settings-from-the-environment.md).
2. With `--case`, it also sends a case: a state, and a criterion that says what a reader that keeps to the letter does in that state. The reader then says whether the text makes it do that, or lets it keep to the letter and do otherwise.
3. It prints `audit: none` when the reader finds nothing. Otherwise it prints one line for each finding: `audit: finding <file>:<line>: "<the exact words>": <why>`. A finding quotes words that are in the text. If a finding quotes words that aren't in the text, the answer is an error, and `audit.sh` exits 2.
4. It exits 0 for none, 1 for findings, and 2 for an error, such as no `claude`, a usage limit or an answer that it can't read.
5. With `--base <ref>`, it audits the change from `<ref>` to `HEAD` in each file that it names:
   - It sends each `##` section that holds a changed line, whole, and marks each changed line. A file with no changed line sends nothing.
   - It reports a finding only on a changed line.
   - With `--case`, it also reads the same sections of the file at `<ref>` with the case. It also reports a finding on an unchanged line when the reading at `<ref>` doesn't report the same words.
6. It runs on Linux, on macOS, and in Git Bash on Windows. It gives `python3` each path in a form that `python3` can open there.

### Criteria

A criterion about what a skill's text makes an agent do is a lazy reading or a human check. A test that finds a phrase in a skill proves only that the phrase is there. A text test pins only an interface: text that a tool reads, such as a line prefix or a label name.

- **Lazy reading:** "Lazy reading `<skill>/<case>`: given <state>, a reader that keeps only to the letter of the changed text <does or doesn't do something>." The builder writes each case as a file `<EVALS_DIR>/<skill>/<case>.md`, with a `## State` section and a `## Criterion` section. `EVALS_DIR` is a setting in `.factory/config`, `evals` by default. The gate already lets an issue with no lock change files in that folder. A case stays in the repo after its issue merges, so a later change to the skill is read against it again.
- **Human check:** "Human check: the owner <does something> and sees <result>." The verifier lists it for the owner, and can't pass it.

### The builder

- Before the PR, the builder runs `audit.sh --base <the PR's base>` on each file of `skills/**/*.md` that the PR changes. Except for a [light change](#a-light-change), it runs it again with each case in `<EVALS_DIR>/<skill>/` of each skill that the PR changes, the issue's own cases included. It fixes each finding and runs the audit again.
- If the builder judges a finding false, it doesn't change the text for it. The PR body quotes the finding and gives the reason.
- When `audit.sh` exits 2, the builder goes to the decision point of [Escalations](factory.md#escalations), such as to run it again. It opens no PR without an audit.
- The PR body lists each `audit:` line.

### The verifier

The verifier runs the trunk's `audit.sh --base <the PR's base>` on each file of `skills/**/*.md` that the PR changes, whatever the issue's labels. Except for a [light change](#a-light-change), it runs it again with each case in `<EVALS_DIR>/<skill>/` of each skill that the PR changes, the issue's own cases included.

- **fail** when a finding stands. Each finding has the cause `code`, because the skill's text is the product. The verifier also fails a lazy-reading case whose file doesn't set up the state that the criterion gives, with the cause `test`.
- **human** when no finding stands and the issue has human checks. The verdict is also `human`, never `pass`, when the builder answered a finding as false and the verifier agrees. The verdict lists that finding for the owner.
- **pass** when no finding stands and the issue has no human check.
- When `audit.sh` exits 2, the verifier gives no verdict and says why. The issue waits.

### The sweep

A sweep clears the old traps of one skill. It runs `audit.sh` on each Markdown file of the skill, whole, once with no case and once with each case in `<EVALS_DIR>/<skill>/`. The builder fixes each finding, or answers it as false with a reason in the PR body, as for a PR's audit. The verifier runs the same audits.

An issue that changes only prose has the label `factory:no-lock`. Its PR may change only Markdown files. See [the gate](merge-gate.md#an-issue-with-no-lock).

### A light change

A light change changes the words of a skill, and not what a reader of the text does. Examples are a change of wording, a move of text and a fix of a typo. See [ADR 0057](../adrs/0057-a-light-label-for-wording.md).

- `/shape` proposes the label `factory:light` for such an issue at gate 2, and the owner approves it with the changeset. `issue.sh new --light` gives the issue both `factory:light` and `factory:no-lock`. Only the label makes an issue light.
- Its criteria name each file and the change in it. It has no lazy-reading criterion.
- The builder writes no case. It runs `audit.sh --base <the PR's base>` once on each changed file, with no case.
- The verifier runs the same audit once, with no case, and checks that the diff makes only the changes that the criteria name. It fails a light PR whose diff changes what a reader does, with the cause `criterion`.

See [ADR 0036](../adrs/0036-prove-a-skill-change-by-a-lazy-reading.md).

## Out of scope

- Running an agent under test on a scenario. The factory has no eval runner.
- Running the audit in `.factory/check.sh`, CI or the gate.
- A lint that finds the traps by their words. In the lab, a phrase scan found 6 lines in the milestone's skill changes, and none was a trap.
