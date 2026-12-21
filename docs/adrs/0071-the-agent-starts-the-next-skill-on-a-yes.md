# 0071. The agent starts the next skill on the owner's yes

## Context

`/shape`, `/bug` and `/lab` had `disable-model-invocation: true`, so only the owner could start them. Their text told the owner which command to run next. The owner said: "I'm regularly needing to copy a prompt that an agent prepares for me, and sending it back to that same agent." `/shape` also told the owner to start `/loop /run-milestone <M>` in a new session (ADR 0054), although the model could already invoke that skill.

## Decision

- The model can invoke `/shape`, `/bug` and `/lab`. Their descriptions, and that of `/run-milestone`, say to use the skill only when the owner asks for it or says yes to an offer.
- Where one of these skills leads to another, the agent asks the owner, waits, and on a yes starts the next one itself.
- A builder, a lander or a verifier invokes none of the four. ADR 0066 still holds: an agent files no queue issue during a run.
- An offered milestone run starts in a new session when the session has a tool that creates one. Otherwise it starts in the same session.

The owner chose this on 2026-12-21, for `/run-milestone` too. The agent chose to keep the new session where a tool can create it.

## Options rejected

- **Always start the run in the same session.** Each request of the run would resend the context of shaping, which ADR 0054 measured as a large cost.
- **Start the next skill without asking.** The owner decides when a design, a lab or a run starts.

## Consequences

- The owner answers with a yes, and copies no command.
- The limits on when a skill starts are instructions, not a block. A model can start one of these skills too early. The gates inside `/shape` still wait for the owner.
- With no tool that creates a session, a run that follows shaping costs more. The owner can still start it in a new session by hand.

## Status

Accepted.
