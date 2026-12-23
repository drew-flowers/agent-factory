# 0093. Retire the milestone "Easy to adopt"

## Context

The roadmap had a milestone "Easy to adopt": repo onboarding, recipes for the check, an example project, a changelog, `setup.sh --check`, and smaller items. The milestone "Code that follows the domain" takes repo onboarding and `setup.sh --check` (ADRs 0091 and 0092). The owner: "This milestone will do what I really wanted that one to do."

## Decision

The owner retires the milestone. Its other items:

- **Dropped:**
  - The recipes for the check.
  - The example project.
  - The changelog.
  - The setup script for a cloud environment.
  - A way to tell the factory context that the code standards don't hold.
- **Dropped:** two changes to `trunk.sh`. One names the trunk in a new repo before its first push. The other gives a reason when `trunk.sh` can't run the config of the default branch. `/onboard` asks the owner for a first push when origin has no branch, so it doesn't need the first change.
- **Still in the queue:** shared test helpers (#100), and a project's hostile inputs in its `REVIEW.md` (#272).

The owner decided to retire the milestone. The agent sorted its items.

## Options rejected

- **Keep the milestone with its other items.** None of them is what the owner wanted from it.

## Consequences

- The Benchmark job of "Runs on a schedule" has no example project to run on. It needs a project of its own choice.

## Status

Accepted.
