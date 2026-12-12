# 0043. Add four principles, and let the verifier use two of them

## Context

The eight principles of ADR 0035 worked in the runs of milestone 9. But some decisions came back that no principle settled:

- The owner's clarification at a gate became a rule that the owner didn't ask for (#315). The owner removed it.
- The criteria of #222 fit one example that the owner gave, not the goal's purpose. The owner rejected PR #290. Three more fail verdicts in milestone 9 had the cause `criterion` for the same reason (#295).
- A change added its idea at the end of a section, so the text read as if the idea came later (#311).
- The owner decided twice that a finding counts only on words that the PR adds or changes (#278, #279).

ADR 0035 says that the verifier uses only `test-behavior-not-implementation`.

## Decision

- Four principle skills ship with the plugin:
  - `from-first-principles`: a change to a spec, a skill, a doc or code changes each place that its idea touches. Then the result reads as one design. The history goes in the ADRs, the issues and the commits.
  - `clarifications-keep-their-scope`: the owner's words that correct or explain the design change only what they correct. They become a rule, a criterion or a number only when the owner agrees.
  - `criteria-fit-the-purpose`: a criterion covers the class of cases that its purpose names. An example is one case of the class.
  - `findings-are-about-the-diff`: a finding on text or code that the PR doesn't add or change goes to the queue, and doesn't block the PR.
- `/shape` and the builder use the first three. `/bug` uses `criteria-fit-the-purpose`. The verifier and the builder use `findings-are-about-the-diff`, and the verifier also uses `from-first-principles`.
- Each principle names no repo. A principle that only one repo needs is a skill in that repo's `.claude/skills/`.

The owner chose the four principles, and that principles are for any repo. The agent chose their names and who uses each.

## Options rejected

- **`make-operations-idempotent`, and principles from ADRs 0003 and 0015:** the owner: "Principles should be repo agnostic." These came from this repo's own needs.
- **One principle, with the other three as its cases:** the owner chose to keep them as separate changes.
- **The verifier uses only `test-behavior-not-implementation`, as before:** both of the owner's decisions on the diff were about a verifier's findings.

## Consequences

- The verifier can fail a PR for text that reads as added later. That is a judgment, so such a finding is open to the owner at the milestone review.
- One pass of `from-first-principles` rewrites the shipped skills, so that the first runs with the principle read text that meets it.

## Status

Accepted. Supersedes the line of ADR 0035 on which principles the verifier uses.
