## Verification of #602 (issue #596)

Head `24c47d86cfc3afbfdf72478fbab317e227b00dc2`, base `milestone-17`. `.factory/check.sh .` run here: CHECK PASSED (278 test files; the bash 3.2 syntax step was skipped, no bash3.2 on PATH). No fail finding.

### Criteria
1. Refactor PR into the milestone branch with no change in `ACCEPTANCE_DIR` merges and is flagged: `596-gate-refactor-merges.test.sh` passes on the head, fails on the base.
2. Same into the trunk with `AUTO_MERGE=on` gives NEEDS OWNER: same file, same result.
3. A changed named test gives NEEDS OWNER, names the file, adds `factory:needs-human`: `596-gate-refactor-tests.test.sh` passes on the head, fails on the base.
4. A change to a file that isn't a named test is refused and named: same file (add, change, move in, move out, removal). Probe: a mode change of an unnamed test is refused.
5. Each acceptance test needs a `pass` line: `596-gate-refactor-proof.test.sh`. Probe: a named test replaced by a symlink is refused as "didn't run".
6. A verdict naming a lock other than `none` is refused: same file.
7. With a lock tag, the lock's rules apply: `596-gate-refactor-locked.test.sh` (also passes on the base, as expected for rules that stay).
8. `issue.sh new --refactor`: `596-issue-refactor.test.sh`.
9. `setup.sh` creates the label: `596-setup-label.test.sh`.
10. `work-issue` section "A refactor": `skills/work-issue/SKILL.md:154-165`, with step 1 (line 28) and step 7 (line 82).
11. `verify-pr` section "A refactor": `skills/verify-pr/SKILL.md:128-136`, named from step 4 (line 38).
12. `run-milestone` on `LAND: NEEDS OWNER`: `skills/run-milestone/SKILL.md:94`.
13. `shape` says what a refactor is, and step 8 gives `--refactor`: `skills/shape/SKILL.md:107, 127`.
14. `shape` names the exception on each of the four rules: `skills/shape/SKILL.md:106, 109, 113, 232`.

### Amendment
`acceptance/596.1` fixes two heads that were built on another main than the one they ran over, so the gate refused them as behind their base. No assertion changed. Fine.

### Probes
- Kinds of probe: no equality criterion; conflicting criteria and criteria against `merge-gate.md`, `code-design.md`, `factory.md` and ADR 0076 gave no contradiction; no other open issue in milestone 17; the example scenes were run.
- Gate runs: `risk:high` with a named-test change and a `factory-choice:` line (NEEDS OWNER); mode change; symlink; all acceptance tests removed (refused: no results); `human` verdict (merged and flagged); `fail` verdict (refused).
- Old faults: none found.

### Notes for the owner
- After you merge a refactor PR into a milestone branch, the issue stays open with `factory:needs-human`. Only a later gate run on the merged PR closes it, and `run-milestone` reaches that only once your merge is recorded as a decision. Check that this is the flow you want. (From reading; not run.)
- A refactor PR that only you can merge gets no flag for its `factory-choice:` lines: the NEEDS OWNER output in the probe didn't list the line. `docs/specs/merge-gate.md` says the gate flags each such line into a milestone branch. A later run on the merged PR does flag them.
- `skills/run-milestone/SKILL.md:94`: `git diff --name-only` with git's default rename detection prints only the new path of a moved test, and it also lists helper files in `ACCEPTANCE_DIR`.
- `docs/specs/factory.md:30` and `docs/specs/test-lock.md:33` describe builds with and without a lock and don't name the refactor.
- Skill standard 5: `skills/work-issue/SKILL.md:28` and `:156` both define a refactor.

factory-verdict: pass 24c47d86cfc3afbfdf72478fbab317e227b00dc2 acceptance/596.1
