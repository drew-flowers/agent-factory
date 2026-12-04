# 0004. Leave the shared test helpers unlocked

## Context

Locked tests call shared helpers in `test/lib/`, such as the fake `gh`. A PR could change a helper so that a locked test passes without the code being right. Closing that hole would mean locking every helper that any locked test calls.

## Decision

Shared test helpers stay unlocked. Any issue can add to them, and the verifier judges a change to them as it judges any code. The owner decided this hole isn't worth closing. As with the hook that read `git` commands, the cost to the right workflow is higher than the risk.

## Options rejected

- **Lock the helpers with the tests:** every later issue that needs a new helper would need an amendment.
- **Protect `test/lib/` in the gate:** most PRs that add tests would go to the owner.

## Consequences

- The verifier must read helper changes in each PR.
- In projects the factory builds, the first issue that puts a helper in the locked test folder owns it. A queue issue tracks this.

## Status

Accepted.
