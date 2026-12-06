# 0024. Take only the settings that change how the factory runs from the environment

## Context

The owner wants to change a setting such as `PARALLEL` without a PR. Every setting in `.factory/config` changes only through a PR to the trunk. The gate reads its settings from the trunk, and ignores the caller's shell, so that a PR can't change the rules that judge it.

## Decision

- A setting that only changes how the factory runs may come from an environment variable named `FACTORY_<setting>`, which overrides `.factory/config`.
- A setting that the gate reads never comes from the environment.
- Today only `PARALLEL` is such a setting, as `FACTORY_PARALLEL`. The owner: "Happy to start with just parallel."
- The settings of the scripts that wait, such as `FACTORY_CI_WAIT`, already come only from the environment, and don't change.

## Options rejected

- **Every setting from the environment:** a variable left in a shell could then change the gate's rules. The gate could then merge a PR that should wait for the owner.
- **GitHub repository variables:** the owner changes them in the repo's settings, not from a session, and each script would need another call to GitHub.
- **A settings file that isn't committed:** a cloud session starts from a fresh clone, so the file wouldn't be there.

## Consequences

- The owner sets `FACTORY_PARALLEL` in a cloud environment's settings, or in a shell, with no PR.
- Two sessions with different values build different numbers of issues at once. Neither value changes a verdict.

## Status

Accepted.
