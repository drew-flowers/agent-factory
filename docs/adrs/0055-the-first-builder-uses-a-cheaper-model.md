# 0055. The first builder of an issue uses a cheaper model

## Context

Every builder, verifier and coordinating session ran on the session's model, Opus. Builders read the most files and write the most tokens. The verifier catches their faults, so its judgement matters more than the builder's.

## Decision

- `FACTORY_BUILDER_MODEL` in the environment names the model of the first builder of each issue that `run-milestone` starts. When it is unset or empty, the model is `sonnet`.
- After a fail verdict, or after `land.sh` gives the issue to a fresh builder, each later builder of the issue uses the session's model.
- The lander, the verifier, `/shape` and `check-criteria` use the session's model.
- It is a setting from the environment, because it only changes how the factory runs (ADR 0024).

The owner chose cheaper builders. In gate 1, the owner named a risk: a cheaper builder that fails more rounds. So the agent limits the cheaper model to the first round.

## Options rejected

- **Every builder on the cheaper model.** A fault that the cheaper model can't fix would use all four rounds and reach the owner as an escalation. The owner's time comes first.
- **A cheaper verifier.** The verifier is what makes a pass mean something.
- **A setting in `.factory/config`.** The gate doesn't read it, and the owner can change it with no PR.

## Consequences

- An issue that passes in its first round uses the cheaper model for most of its tokens.
- A weak first round costs one round on the cheaper model, then the issue goes on as before.
- The usage lines of the counts show each builder's model, so the owner can see if the first round fails more often.

## Status

Accepted. Superseded in part by 0067: each builder uses the cheaper model.
