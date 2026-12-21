# 0036. Prove a skill change by a lazy reading, not by evals

## Context

ADR 0032 judged a change to prose by evals. A runner ran an agent through the skill on a scenario several times. A second model graded each run. In milestone 9 this cost a lot. The PRs report about 105 runs for #264, 84 for #246 and 48 for #271. Each run was a full agent session plus a grader. A usage limit stopped a run of #271. The evals also ran only for an issue that changed only prose, and only the issue's own scenarios. #271 changed `verify-pr` and `work-issue`, and the other scenarios of those skills didn't run.

The lab topic `verify-skill-changes` asked whether there is a cheaper proof. Its E2 read the milestone's skill changes and found nine traps: history, escape hatches, rules written for one incident, and one rule in several places. A scan for phrases found none of them. Its E3 gave one paragraph to Haiku, in one call with no tools. It asked Haiku to list the traps. The call found the escape hatch in 3 of 3 runs, and answered `none` in 3 of 3 runs once the hatch was removed. The 24 calls cost $0.026 in all.

## Decision

- The factory stops using evals. Nothing in the factory runs an agent under test to judge a skill change.
- A skill change passes when it survives a lazy reading. A lazy reader keeps to the letter of the changed text, and still does what the change is for.
- What must always hold is a script, and a locked test proves it.
- Skill text follows the standards for editing skills. One file of a new skill, `audit`, holds them.
- `audit.sh` sends the changed text, the standards and an optional case to a small model. It makes one call, with no tools. The builder runs it before the PR. The verifier runs it on the skill text of every PR, whatever the issue's labels.
- A criterion about what a skill's text makes an agent do is a lazy reading of a named case, or a human check.
- No automated suite starts a real Claude session.

The owner made these decisions in the lab topic, and chose the lazy reading of a named case and the audit of every PR at `/shape`. The agent designed the rest from that intent.

## Options rejected

- **Evals, with fewer runs or a cache:** each run is still a full agent session, and only the issue's own scenarios run.
- **Standards only, with no case:** the audit would check how the text is written, and not whether it does what the change is for.
- **A lint for the traps:** in E2 a phrase scan found 6 lines, and none was a trap.
- **The audit only on an issue that changes only prose:** issues with locked tests change skills too, and a reading costs about $0.001.
- **The audit in the check or in CI:** each run of the check would start a model session, and a varying answer would block unrelated PRs.

## Consequences

- `eval.sh`, `evals/` and the eval steps of `work-issue`, `verify-pr` and `shape` go. The owner retires the locked tests of `eval.sh`.
- A false finding reaches the owner as a human check, so the owner judges what the standards mean at the milestone review.
- The audit reads only the text that it is given. A fault that shows only when an agent acts across several steps is outside it, and a human check covers it.
- The gate keeps its rule for an issue with no lock, with no change. The lazy-reading cases live in `EVALS_DIR`, which that rule already allows.
- Each case stays in the repo. A later change to the skill is read against every case of that skill, at about $0.001 for each.

## Status

Accepted. Supersedes 0032. Superseded by 0064.
