# 0067. Every builder uses the cheaper model

## Context

ADR 0055 put only the first builder of an issue on `FACTORY_BUILDER_MODEL`, and each later builder on the session's model. The reason was a fear that a cheaper model would fail more rounds. In milestone 16, 3 of the 6 verdicts after an Opus builder were fails, and 3 of 3 after a Sonnet builder. Most fails after Opus came from audit findings (ADR 0064). Retry builders on Opus were 33% of the usage of six issues.

## Decision

- Each builder of an issue runs on `FACTORY_BUILDER_MODEL`, `sonnet` when it is unset or empty.
- A builder of an issue whose PRs hold two fail verdicts or more runs on the session's model. `builder-model.sh` counts them.
- The lander and the verifier keep the session's model, as ADR 0055 says.
- The brief of a builder names the docs of its issue's `## Docs` section, and each file that its criteria name. The brief of a fix round also names each file that the findings name. It tells the builder to start from the findings, the PR's diff and those files.
- Before a builder changes a skill's text, it reads the whole file. A criterion that names a group, such as "another actor", gets a case for each member.

The owner asked for this on 2026-12-21.

## Options rejected

- **No builder on the session's model.** A fault that the cheaper model can't fix would use all four rounds and reach the owner.

## Consequences

- An issue's builders cost about half as much.
- `factory-usage:` lines show whether the first two rounds on the cheaper model fail more often.

## Status

Accepted. Supersedes the part of ADR 0055 on later builders.
