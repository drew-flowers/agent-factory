# 0047. Each escalation states its question, and each decision is on an issue

## Context

In milestone 6 of a project that uses the factory, the counts missed decisions and quoted one that nobody could classify:

- The owner raised a time limit in a conversation with the agent, and a PR that the owner merged made the change. No escalation or decision recorded it, so the counts showed nothing.
- One decision was a bare "A". The counts quoted only that line, without the question that it answered.
- A decision that worked round a fault of the plugin's tooling was listed as a decision that no principle covers.

In the session that read this milestone, the owner and the agent classified each escalation easily, from its question and its answer.

## Decision

- The first line of an escalation, after `factory-escalation:`, states the question that the owner decides.
- The owner can unblock a run in a conversation with the agent that runs it. The owner can also unblock it by a PR that the owner merges for the run. Then the agent records the decision on the blocked issue before it acts. If the issue has no escalation for it, the agent posts one. Then it posts a `factory-decision:` that quotes the owner's words.
- The counts list each escalation of the milestone. Each item gives the first line of the escalation, which states its question, and the first line of its decision, with the links of both. The owner reads the list at the milestone review.
- The queue issue of decisions that name no principle quotes each decision with the first line of the escalation that it answers.
- `/shape` names the kind of each such decision: a principle, a rule or a fix for tooling. When the kind is a fix for tooling, `/shape` proposes the fix after one decision. A principle or a rule still needs two decisions of one kind.

The owner decided that nothing classifies the escalations.

## Options rejected

- **A kind on each escalation, such as intent, criterion, tooling or follow-up, and a count of the avoidable kinds.** The agent that is stuck labels its own escalation, so the count measures how it labels. The owner doubted that the label could be trusted.
- **`/shape` classifies the escalations with the owner, and records a tally.** The question and the answer were enough for the owner to classify them. A tally adds work that the owner didn't need.
- **A label in the run, which `run-milestone` checks at the end.** More machinery, and an agent checks an agent.

## Consequences

- Each decision that unblocks a run is on an issue, so the counts and `/shape` see it.
- A quote of a decision says what it decided.
- No number in the milestone PR tracks avoidable escalations. The owner judges them from the list.
- ADR 0044 doesn't change, except that a fix for tooling needs one decision.

## Status

Accepted.
