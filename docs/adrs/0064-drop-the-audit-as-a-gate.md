# 0064. Drop the audit as a gate

## Context

ADR 0036 made a lazy reading by a small model, `audit.sh`, the proof of a change to a skill's text. The builder and the verifier each ran it once with no case, and once with each case of each skill that a PR changed. That was 15 to 90 runs for each verification.

The audit doesn't give the same answer twice on the same text. On #544, one line was flagged in 7, then 9, then 12 runs. In milestone 16, PR #551 had 13, 12, 26 and 22 audit lines in its four verdicts, and 4, 2, 1 and 0 fail findings. Each milestone 16 PR ended `human`, so the owner reviewed it anyway. Each was a change of about 40 lines, and each cost about $11 to land. Landers took 47% of the usage of six issues. Milestone 14 was mostly a sweep of old audit findings, and the audit kept finding new ones: queue issues #553, #556, #557, #558 and #560.

## Decision

- No step of the factory runs `audit.sh`: not the builder, the verifier, `/shape` or the check. The tool stays in the plugin, and a person or a session can run it by hand.
- The standards for editing skills stay, as a guide that the builder writes to. The verifier reads the changed words once against them, and each place that breaks one is a note for the owner.
- A criterion of an issue that changes only prose names a file and the change in it, or is a human check. Lazy-reading criteria and their case files go out of use. `check-criteria` drops its probe of lazy-reading states.
- The owner reads each change to a skill's text at the milestone review.

The owner chose this on 2026-12-21: "The audit sounds worse than useless, it's actively harmful", and "Make the PR".

## Options rejected

- **Fail only on findings on the words that a round changed.** The owner agreed to this at first (#561). Then the owner chose to drop the audit, because a reading that varies from run to run is no gate.
- **Run the audit in CI, once for each commit.** It is still a reading that varies from run to run, and CI would need a key for the model.

## Consequences

- Nothing checks a skill's text for loopholes automatically. The owner reads prose diffs at the milestone review.
- The 169 case files in `evals/` stay in the repo, unused. A later change can remove them.
- Open `factory:no-lock` issues whose criteria are lazy readings, such as #548, need their criteria rewritten as named changes before a builder takes them.

## Status

Accepted. Supersedes ADR 0036 and ADR 0053.
