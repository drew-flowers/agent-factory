# 0053. A PR's audit reports only its change

## Context

The builder and the verifier ran `audit.sh` on a range of lines around each change, with each case of the skill. The reader reported traps in any line that it read, so most findings were on old words. `findings-are-about-the-diff` sent each one to the queue. By the end of milestone 13, 39 queue issues held old findings, and about 20 of them came from milestone 13. One PR could give many findings on the same old lines, one for each case (#451). Some findings were false, because the range left out the words that a rule depends on (#422, #353).

## Decision

- `audit.sh --base <ref>` finds the changed lines itself. It sends each `##` section that holds a changed line, whole, and marks the changed lines.
- It reports a finding only on a changed line. With a case, it also reads the same sections at `<ref>`. It reports a finding on an unchanged line when that reading doesn't report the same words. Then a change that makes an old line into a trap, such as a deleted guard, still fails.
- A PR's audit files no queue issue for an old trap. A sweep finds the old traps: it reads a whole skill with each of its cases. Milestone 14 runs one sweep for each skill.

The owner chose this design. The audit is accurate on the words that it reads. The PR that makes a trap finds it, or a sweep finds it, so the factory finds each trap once.

## Options rejected

- **More context, and old findings still go to the queue.** The findings are truer, but each PR still files the old traps that it reads, one issue for each case that finds them.
- **Findings only on changed lines, with no reading at the base.** A change that deletes a guard makes the trap in unchanged words, and no finding would show it.
- **A rule that says when `/shape` takes the old findings of a skill.** With no old findings in the queue, the rule has nothing to take.

## Consequences

- The queue gets no issue from the audit's reading of old words.
- An old trap waits for the next sweep, or for a PR that changes its words.
- A case costs two calls to the reader in place of one, about $0.001 more.

## Status

Accepted. Superseded by 0064.
