# 0022. Take the owner's decision from a `factory-decision:` comment

## Context

A builder escalates when it is stuck or the issue is wrong: it comments on the issue and adds `factory:needs-human`. `run-milestone` skips such an issue. No text said who removes the label, or what starts the issue again (lab gap G1). So an escalated issue stayed stuck until someone worked on it by hand.

The builder, the verifier and the owner all post as the same GitHub user. So a comment's author can't tell the owner's decision from an agent's comment.

## Decision

- An escalation is a comment on the issue that starts with `factory-escalation:`, and the label `factory:needs-human`.
- A decision is a later comment on the issue that starts with `factory-decision:`, from someone with write access. The owner types it, or tells an agent in a session to write the owner's words under that mark.
- A script finds the newest decision that is later than the newest escalation.
- For an issue with a decision, `run-milestone` removes `factory:needs-human` and gives the escalation and the decision to a fresh builder.

The owner decided this: "If a decision is needed, treat a GitHub comment beginning with factory-decision as that decision." The mechanics are the agent's.

## Options rejected

- **A machine account for agents, named in an `AGENT_LOGINS` setting:** the owner said that it "complicates setup too much for adopters".
- **The app that posted a comment (`performed_via_github_app`):** an agent in a cloud session then can't write down the owner's decision.
- **A footer on each comment that an agent writes:** a comment where an agent left the footer out counts as the owner's.
- **Any later comment counts as the decision:** an agent's plain comment would then start the issue again.

## Consequences

- An agent that writes the mark with no owner looks the same as the owner. Nothing on GitHub checks it. The owner accepted this risk, as ADR 0008 accepts it for a verdict.
- A decision that doesn't decide, such as "let me think", still starts a builder, and the builder escalates again. The owner: "I think that's fine to re-escalate if a reply doesn't answer the question."
- A PR that the gate sends to the owner is different. The owner's act there is the merge, not a comment, and the clean-up workflow then removes the label.

## Status

Accepted.
