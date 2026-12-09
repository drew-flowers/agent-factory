# 0033. Name the principles that settle decisions

## Context

Milestone 9 makes "sound technical principles" decide which questions and escalations reach the owner (ADR 0028). The docs used the phrase six times and defined it nowhere. So each agent used its own principles, and the line between deciding and escalating drifted.

pstack, a plugin for Cursor, keeps short named principles, each with a trigger. Its agents read them before the work, and cite one by name where it changes a decision. A person steers the agent with a principle's name. pstack has 24 principles and no measurements of them.

## Decision

- The factory takes pstack's mechanism, and not its list. The owner decided this.
- The principles are one file that the owner owns, `docs/principles.md`. Builders and `/shape` read it from the base branch, so a PR can't change the principles that guided it. `PROTECTED` in `.factory/config` matches it, so the gate sends a PR that changes it to the owner.
- The file starts with how to use the principles: the precedence, the rule to ask only about intent, and the rules for citations. Then come the owner's own guiding principle, and seven principles for the moments where the factory loses rounds or asks the owner.
- Precedence: the criteria and the locked tests, then the specs and the ADRs, then the rules and `REVIEW.md`, then the principles, then the agent's taste. A principle never changes what a criterion means.
- A citation is a line `factory-principle: <name>: <the choice it changed, and the option it rejected>`. An agent cites a principle only where it changed a choice. An escalation has a line `factory-considered: <names>: <why none settles the question>`, which isn't a citation.
- The verifier judges correctness. It uses only `test-behavior-not-implementation`, to find a weak test, and never fails or passes a PR because of a principle.
- `setup.sh` installs a default file in a new project's docs folder, and never overwrites one. The default is `skills/shape/templates/principles.md`: this file's guide and each entry whose `From:` doesn't name this repo.
- `counts.sh` counts the citations by name, and the escalations whose `factory-decision:` names a principle. Such an escalation is a fault: a principle would have settled it.
- The second phase waits for the harness of ADR 0031 and for a milestone built with the first phase. It turns recurring decisions into candidate principles, measures each principle with an eval and the harness, and removes a principle that earns nothing.

The owner decided the mechanism, the phases and the place of the first phase in milestone 9. The agent designed the rest from that intent.

## Options rejected

- **pstack's 24 principles:** a long list becomes a checklist, and it adds to skills that are already long. Some of its entries contradict this repo, such as "minimize the diff" against ADR 0030.
- **One skill for each principle:** a PR can change a skill, and the owner must own the principles.
- **The verifier judging the principles:** the verifier judges correctness (ADR 0014). A principle guides a choice. It doesn't make a finding.
- **A citation for each principle that the agent read:** citations would become a form. Only a changed choice gives a citation meaning.

## Consequences

- An escalation reaches the owner already checked against the principles. A decision that a principle settles stops reaching the owner.
- The owner can steer with a principle's name, from a phone.
- Until the second phase, nothing proves that the principles help. The counts show how often agents use them.

## Status

Superseded by 0035.
