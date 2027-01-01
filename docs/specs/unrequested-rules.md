# Unrequested rules

How the owner sees each rule that an agent added and nobody asked for, and how the owner gets rid of one.

## Intent

### Core

A rule in text that agents load changes what every later agent does. So the owner sees each rule that no criterion asked for before it reaches the trunk, and can have it removed. The quantity that matters: unrequested rules on the trunk that the owner never saw, which must be none.

### Derived from the core

- The verifier finds the rules, because it reads the whole diff against the criteria. A script can't judge what a sentence asks of its reader.
- The gate carries each reported rule to the owner, because a fixed rule doesn't forget. No cap hides one.
- An unrequested rule can be a good one. So it fails no PR, and the owner decides.
- The owner's merge accepts each rule that the milestone PR shows. The owner acts only to remove one.
- The list holds only changes of what a reader does. A list that fills with changes of wording is a list that the owner stops reading.
- A model makes the list, so it can miss a rule. The list says so, and it names each PR for which the verifier reported nothing.

### What would feel wrong

- A long list of small changes of wording.
- A list that looks complete and isn't.
- A rule that the owner asked for, with an exception that the owner never saw.
- A rule that the owner removed, and that an agent still follows.

## Domain model

| Thing | States | What changes them | What it refuses |
|---|---|---|---|
| Unrequested rule | Listed, accepted, removed | The verifier reports it: listed. The owner merges the milestone PR: accepted. The owner names it, and the PR that undoes it merges: removed. | An agent's own acceptance. |

- Each unrequested rule that the verifier reports reaches the owner before the trunk. Keeper: the gate. Breaking scene: the milestone PR is open. An issue that the owner sent back merges with an unrequested rule, and the owner merges the milestone PR before the run writes its body again.
- An unrequested rule fails no PR. Keeper: the verifier. Breaking scene: a PR meets each criterion, adds one unrequested rule, and gets a `fail`.
- A rule that the milestone PR shows as removed is gone. Keeper: `run-milestone`. Breaking scene: the owner names rule 2, the milestone PR shows it as removed, and the skill still has its words.
- A rule that the owner named isn't forgotten when the owner merges first. Keeper: the next run of `run-milestone`. Breaking scene: the owner names rule 2 and merges a minute later. The rule stays on the trunk, and no issue asks for its removal.
- A number names one rule for good. Keeper: `run-milestone`. Breaking scene: the owner writes "remove 2". The run writes the list again with new numbers, and then removes another rule.

## Behaviour

`unrequested_rules.tla` is the model of these paths.

### What counts

An unrequested rule is a change of text that agents load, that changes what a reader does, and that no criterion of the issue names. The text is that of the Markdown files that agents load: the skills with their references and templates, the specs, the ADRs, and each `CLAUDE.md` and `REVIEW.md`.

- A change that adds, changes or removes a rule, a step, a condition, an exception, a limit or an item of a list counts.
- When a criterion asks for a rule and the PR gives a wider or a narrower one, the difference counts. An example is a limit that a criterion names, with an exception that no criterion names.
- A change of wording doesn't count, and neither does a move of text.
- A change that keeps other text in agreement with a criterion doesn't count.
- A choice in a `factory-choice:` line doesn't count, because the gate flags it already.

### The verifier's report

- The verifier goes through each changed place of the text that agents load. It says for itself which criterion names the change, or why the change doesn't count.
- It writes one line in the verdict comment for each unrequested rule: `factory-unrequested-rule: <file>:<line>: "<the words>": <what a reader now does differently>`. When it can't say what a reader now does differently, the change doesn't count.
- When it finds none, it writes `factory-unrequested-rule: none`.
- The verdict stays as it is. The rule isn't also a note for the owner.

### The gate

- The gate reads the lines from the comment that holds the verdict that it uses. A line in any other comment doesn't count.
- Into a milestone branch, it flags each unrequested rule. When the milestone PR is open, it first posts the rules as a comment on that PR. When that call fails, it doesn't merge.
- When an issue's PR goes into the trunk, an unrequested rule sends it to the owner, also when `AUTO_MERGE` is on. The milestone PR has no verdict, and the gate doesn't run on it.

### The milestone PR

- The milestone PR lists the rules that the gate flagged, in a section `## Unrequested rules`, above `## Flags`. They aren't also in `## Flags`. The section has no cap. Each line has a number, the place, the words, what a reader now does differently, and the issue.
- The section says that a model made the list and can have missed a rule. It names each merged PR whose verdict comment has no `factory-unrequested-rule:` line.
- Each time `run-milestone` writes the body, it keeps the number of each rule that the body holds, and gives each new rule the next number. So a rule that the gate posted as a comment gets its number with the next write of the body.
- A removed rule keeps its line. The line says that the rule is removed only after the PR that undoes it merged.

### Removing a rule

- The owner comments `factory-rules: remove 2, 5` on the milestone PR. The owner can also say so in a conversation, and name a rule that has no number yet by its words. The session then writes the body again if the rule has no number, and posts the comment with the owner's words.
- `run-milestone` reads each such comment, not only the newest one. It applies only a comment whose author has write access to the repo. It creates one issue in the milestone for the named rules that no earlier issue undoes. Then it comments `factory-rules: filed`, with each number and its issue. The issue undoes each change: it takes out the words that a PR added, and puts back the words that a PR removed. It gets no other approval, because the owner's comment approves it. It goes through the verifier and the gate as each other issue does.
- When the owner merged first, the next run of any milestone reads the comments on each merged milestone PR. It compares each named rule that the PR doesn't show as removed with the text on the trunk. It creates one queue issue for each such milestone PR, with the changes that are still there, and comments `factory-rules: filed`.

See [ADR 0107](../adrs/0107-show-the-owner-each-unrequested-rule.md) and [ADR 0108](../adrs/0108-post-a-rule-on-the-open-milestone-pr-first.md).

## Out of scope

- Behaviour of the product that no criterion asks for. A search of this repo's verdicts found none in code.
- A rule that was on the trunk before the PR.
- A proof that a new rule works. See [ADR 0039](../adrs/0039-prove-a-skill-change-by-reading-the-diff.md).
- A rule in a file that isn't Markdown, such as a script or a template of the config. Locked tests and code review cover it.
- Rules in Claude's memory files, which no PR changes.
