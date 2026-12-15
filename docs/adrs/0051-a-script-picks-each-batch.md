# 0051. Give "waits for the owner" one state, and let a script pick each batch

## Context

Milestone 12 found five traps in the prose of `run-milestone` step 2, which picks a batch: #411, #415, #419, #421 and #373.

- The resume rule ("They're the batch: resume them all") could give a builder an issue that waits for the owner, when the issue also had `factory:in-progress`.
- A decision that `run-milestone` recorded after a conversation with the owner had no `factory:needs-human`. Step 2 finds a decision only on an issue with that label, so no step gave it to a builder (#399).

A wait for the owner had several forms: a builder's escalation, `LAND: REFUSED`, `LAND: NEEDS OWNER`, a closed approval PR, a decision in a conversation. Each form had rules of its own. In a milestone the gate never returns `NEEDS OWNER`, because it turns each rule that needs the owner into a flag.

## Decision

- An issue waits for the owner when its newest `factory-escalation:` has no `factory-decision:` after it. It has `factory:needs-human`. Each way into the state posts the escalation and adds the label, including a decision that `run-milestone` records after a conversation.
- `pick-batch.sh <M>` picks each batch, and step 2 of `run-milestone` acts on what it prints. It prints one line for each open issue of the milestone. The line says one of these:
  - The issue waits, or depends on an issue that waits.
  - The issue has a decision.
  - The state of the issue's approval PR.
  - The run resumes the issue.
  - The issue is ready, and is in the batch.
  - The run skips the issue, and the reason.

  Locked tests prove its rules.
- Whether a decision chooses an option with **Needs** stays a judgment of `run-milestone`. The owner's decision is free text, such as "Let's just do option 1".

The owner chose the script. The agent proposed the one state.

## Options rejected

- **Keep the rules in prose, and give "waits for the owner" one state.** It fixes the traps known today. A lazy reading checks only the cases that someone writes, and each change to the prose can make a new trap.
- **A script that also judges which option a decision chose.** It would need the owner to answer in a fixed form.

## Consequences

- No wording can make a run give a waiting issue to a builder.
- Each change to how the script picks a batch changes the script and its locked tests. The tests of `decision.sh` show that such a lock can be large.

## Status

Accepted.
