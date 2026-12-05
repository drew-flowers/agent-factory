# 0016. Name the judged lock in the verdict

## Context

The verifier judges each amendment to the locked tests. But a lock made after the verdict still counted. A builder changed a locked test, got a pass, and then asked for an amendment lock at the same commit. The gate merged, and the verifier never judged that amendment. The lab found this as F2, and probe P2 shows it.

## Decision

The verdict line gains a third field, the newest lock tag that the verifier judged: `factory-verdict: <pass|fail|human> <commit> <lock>`. The gate refuses when the newest verdict names any lock but the newest one on origin. A line with no lock isn't a verdict. The owner approved the outcome in the roadmap. The mechanics are the agent's.

## Options rejected

- **Compare times:** a git tag has no time of its own, and a tag that the owner makes by hand has no comment.
- **Count a line with no lock as a verdict on the first lock:** two formats to explain. The change reaches the trunk in one merge, so one format is enough.
- **Trust only the verifier's verdicts:** [ADR 0008](0008-gate-trusts-any-verdict.md) rejected that.

## Consequences

- The format changes for `verify-pr`, which writes the line, and for the gate, which reads it. Both change in one milestone.
- A session that started before that milestone merged still has the old `verify-pr` text. Its verdicts don't count. The gate's refusal says that the verdict names no lock.
- A builder can still post a verdict of its own that names the newest lock. ADR 0008 accepts that.

## Status

Accepted.
