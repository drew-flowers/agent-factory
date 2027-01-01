# Skill changes

How the factory changes a skill's text, and how the owner knows that the change landed as intended.

## Intent

### Core

A change to a skill's text reaches the owner as a diff that they read at the milestone review. The builder writes it to the standards for editing skills, and the gate checks only what a script can decide. The quantity that matters: what the owner must read to trust a change, against what the change costs to land.

### Derived from the core

- What must always hold is a script, and a locked test proves it. The skill's text only says when to run the script. So a rule that moves to a script leaves one sentence, which says when to run it, and that sentence needs no reading of the rule.
- Skill text follows [the standards for editing skills](#the-standards-for-editing-skills). The builder writes to them, and the verifier reads the changed words against them once. A place that breaks a standard is a note for the owner.
- A reading by a model varies from run to run on the same text, so no such reading fails a PR. In milestone 16, a PR's audit lines rose over its rounds while the findings that stood fell to none. See [ADR 0064](../adrs/0064-drop-the-audit-as-a-gate.md).
- No automated suite starts a real Claude session: not `.factory/check.sh`, CI or the gate.

### What would feel wrong

- A round of the factory that fails on a finding that a second run doesn't give.
- An instruction that a fresh reader can't follow without the history, such as a contrast with what the skill did before.
- A way out of a rule that the reader decides or brings about, such as "if you can't", "unless" or "use your judgement".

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

`skills/audit/tools/audit.sh` reads skill text lazily, when a person or a session runs it by hand. No step of the factory runs it: `audit.sh [--base <ref>] [--case <file>] <file>[:<from>-<to>]...`.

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

A criterion of an issue that changes only prose names a file and the change in it, or is a human check. A test that finds a phrase in a skill proves only that the phrase is there. A text test pins only an interface: text that a tool reads, such as a line prefix or a label name.

- **A named change:** "`skills/<skill>/SKILL.md`: <the change>." The verifier reads the diff for it.
- **Human check:** "Human check: the owner <does something> and sees <result>." The verifier lists it for the owner, and can't pass it.

### The builder

- Before the builder changes a skill's text, it reads the whole file that holds the text. Then the new lines agree with the rest of it.
- It writes to the standards for editing skills, and runs `.factory/check.sh`. [Tests of the factory](tests-of-the-factory.md#behaviour) says what the check runs.

### The verifier

- It reads the diff for each change that a criterion names. A named change that the diff lacks is a fail finding, with the cause `code`.
- It reads the changed words once against the standards for editing skills. Each place that breaks a standard is a note for the owner. A note doesn't change the verdict.
- It reports each change of what a reader does that no criterion names, as [unrequested rules](unrequested-rules.md#the-verifiers-report) says. Each other change that no criterion names is a note for the owner.

An issue that changes only prose has the label `factory:no-lock`. [The gate](merge-gate.md#an-issue-with-no-lock) says which files its PR may change.

### A light change

A light change changes the words of a skill, and not what a reader of the text does. Examples are a change of wording, a move of text and a fix of a typo. See [ADR 0057](../adrs/0057-a-light-label-for-wording.md).

- `/shape` proposes the label `factory:light` for such an issue at gate 2, and the owner approves it with the changeset. `issue.sh new --light` gives the issue both `factory:light` and `factory:no-lock`. Only the label makes an issue light.
- Its criteria name each file and the change in it.
- The verifier checks that the diff makes only the changes that the criteria name, as [The verifier](#the-verifier) says.

See [ADR 0064](../adrs/0064-drop-the-audit-as-a-gate.md), which supersedes [ADR 0036](../adrs/0036-prove-a-skill-change-by-a-lazy-reading.md).

## Out of scope

- Running an agent under test on a scenario. The factory has no eval runner.
- Running the audit in `.factory/check.sh`, CI, the gate, the builder or the verifier.
- A lint that finds the traps by their words. In the lab, a phrase scan found 6 lines in the milestone's skill changes, and none was a trap.
