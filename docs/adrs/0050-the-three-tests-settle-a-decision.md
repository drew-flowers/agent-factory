# 0050. Let three tests settle a decision, at one decision point

## Context

The principles were meant to let a builder decide without the owner. In milestones 9 to 12, they settled no escalation. Each `factory-considered:` line named a principle that pointed to an answer, and then a rule that ranks above it:

- On #388, the gate quoted the footer of an issue as a reason, and criterion 3 required it. The builder saw the fix and recommended it. It escalated because `work-issue` sent each reinterpretation of a criterion to the owner, and `downstream-from-intent` chose only among options that meet every criterion. The owner chose the recommended option, and said: "I don't think this really required escalation."
- On #251, a third run of the audit showed that its error did not repeat. The builder escalated, because a step said to escalate after two exits with code 2, and "A principle does not change that rule."

The cause was in the text. The precedence put the principles last. Each principle applied only to what the criteria and the docs leave open. `work-issue` had 13 steps that said "escalate", and a step ranks above a principle. Step 7 said "Stopping early costs little", which made an escalation look free.

The owner said how they decide an escalation. They choose the option that best serves the goal, is easiest to maintain, and fits existing patterns with no special case. They said that the principles are meant to authorize builders to decide.

## Decision

- Each step of `work-issue` that stops the work sends the builder to one decision point. A fix goes there too when it needs a behaviour that a criterion's words don't give, such as a case that the criterion doesn't address.
- There, the builder lists each option that is in its power and that the gate could accept. It judges each option by three tests:
  1. It best serves the issue's Goal.
  2. It is the easiest to maintain.
  3. It is the most consistent with the existing patterns, with no special case.
- The builder takes an option without the owner when all of these hold:
  - The option is the best on all three tests.
  - The options don't differ in intent.
  - The option contradicts no line of the specs and the ADRs. So a later builder's criteria, docs and code stay true, and no builder needs to re-ground itself on an earlier choice.
  - The option contradicts no criterion of another open issue of the milestone. It also changes nothing that such a criterion names, such as a line prefix, a label, a command or a file.
- The option may give the issue's own criterion such a behaviour. The builder may amend the lock for that case, within the two amendments that `docs/specs/test-lock.md` allows. A choice's amendment counts toward the two.
- The PR body records each choice: `factory-choice: <what stopped the work>: <the option taken>: <why it is the best on the three tests>`. The verifier judges each line, and fails the PR with the cause `criterion` when the choice breaks a condition of the take-without-the-owner list.
- In a milestone, the gate flags each `factory-choice:` line for the milestone review. Into the trunk, the line sends nothing to the owner: `AUTO_MERGE` and the risk label decide, as before.
- The builder escalates in each of these cases:
  - The options differ in intent.
  - No option is the best on all three tests.
  - An option needs a change to a spec or an ADR.
  - Only the owner can act.

  It also escalates when the only way forward is clearly wrong, such as a way round a locked test or a failing check. "Stopping early costs little" goes.

The owner chose that the three tests decide, both for a criterion and for any escalation. The owner set the limits for the specs, the ADRs and the other open issues. The agent proposed the one decision point, the `factory-choice:` line and the verifier's check.

## Options rejected

- **Each reinterpretation of a criterion goes to the owner.** The criteria are the owner's words, but #388 shows that the Goal can settle the fix. It cost the owner a touch for no decision of intent.
- **The choice must also serve the milestone's "done when".** It catches more, but the verifier can't check it with a clear yes or no.
- **Each builder re-grounds itself on the choices of the issues that it depends on.** It costs each builder more reading. With the limits for the specs, the ADRs and the other open issues, the criteria, the docs and the code already agree with each choice.
- **A PR into the trunk with a `factory-choice:` waits for the owner.** The owner chose that it can merge.

## Consequences

- An escalation reaches the owner only for intent, for a change to the docs, or for work that only the owner can do.
- The owner sees each choice once, as a flag at the milestone review.
- A builder's choice can change how a criterion is met. The verifier and the flag are what keep that honest.
- The precedence of the principles changes: the three tests can settle how a criterion is met.

## Status

Accepted.
