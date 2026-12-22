## Verification of PR 602 (issue #596)

Head: 24c47d86cfc3afbfdf72478fbab317e227b00dc2. Base: milestone-17. Latest lock judged: acceptance/596.1 (amendment on origin, reason in the issue's factory-lock comment; the change is to fixture setup only, no assertion changed, so it is accepted).

Check: `.factory/check.sh .` at the head passed, including the six `test/acceptance/596-*` tests and `test/work-issue/gate-refactor-after-merge`.

### Criteria
- Example, refactor in a milestone, script change only: merges and flags "issue #5 is a refactor with no lock of its own". Proven by `596-gate-refactor-merges.test.sh`.
- Example, trunk with AUTO_MERGE=on: GATE: NEEDS OWNER with the same reason, no merge. Proven by the same test.
- Example, named test changed in a milestone: NEEDS OWNER, reason names the file, `factory:needs-human` added, no merge. Proven by `596-gate-refactor-tests.test.sh` (`owner edit`, via `rf_owner`).
- Refusal of an unnamed ACCEPTANCE_DIR add, change, move or removal, with the reason naming the file: `596-gate-refactor-tests.test.sh`, including moves in and out and a newline in a name.
- Each acceptance test needs a pass line, with the reason naming each fail or missing line: `596-gate-refactor-proof.test.sh`.
- Verdict naming any lock other than `none` refused: `596-gate-refactor-proof.test.sh`.
- `factory:refactor` with a lock tag on origin follows the lock rules: `596-gate-refactor-locked.test.sh`.
- `issue.sh new --refactor`: labels, label creation, and refusal with no API call for `--no-lock`, `--light`, `--type bug` in either order: `596-issue-refactor.test.sh`.
- `setup.sh` creates `factory:refactor`: `596-setup-label.test.sh`.
- `skills/work-issue/SKILL.md` "A refactor" section, with each item the criterion lists, and step 7 item 1 naming it: read in the diff, present.
- `skills/verify-pr/SKILL.md` "A refactor" section, with the three fault rules, `none` as lock, and the reference from step 4: read in the diff, present.
- `skills/run-milestone/SKILL.md`, LAND: NEEDS OWNER posts and reports an escalation that asks for the merge and names each changed locked test: read in the diff, present.
- `skills/shape/SKILL.md`: refactor definition, `## Locked tests` rule, "as few issues as possible", and `--refactor` in step 8: read in the diff, present. Each of the four rule lines names the refactor exception: read, present.

### Probes
- Lock order: `acceptance/596` is the first commit on the branch (one commit on top of the base, only `test/acceptance` files). The head's `test/acceptance` tree equals `acceptance/596.1`.
- Test strength (this issue is risk:high), by changing the code in a scratch copy: (A) the named-test check disabled, so every changed file counts as named: the refactor tests fail. (B) the refactor's pass-line check disabled: the proof tests fail. (C) the owner-only flag removed: the refactor tests fail. The tests are sensitive to each.
- The gate tests use the repo's fake `gh` and stub check, as CLAUDE.md describes for `merge-gate.sh`.
- Open issues of milestone 17: only #596. No knock-on criterion in another issue.
- The PR body holds no `factory-choice:` or `factory-criterion-narrowed:` line.

### Old faults
None found.

### Notes for the owner
- `docs/README.md`, term "Locked tests", says nothing may change a locked test except two amendments. The refactor route (ADR 0076, and `docs/specs/test-lock.md`) allows the owner's merge to change one. The index term is now incomplete. The docs belong to the owner.
- `skills/shape/SKILL.md`, the line "A refactor is the exception to the first rule", refers to a rule by its position. The refactor exception is restated in several places (step 7, step 8, the `## Locked tests` template, "Risk labels", and in `work-issue`, `verify-pr` and `merge-gate.sh`'s spec). Each is correct, but a later edit to one rule must change all of them.

factory-verdict: pass 24c47d86cfc3afbfdf72478fbab317e227b00dc2 acceptance/596.1
