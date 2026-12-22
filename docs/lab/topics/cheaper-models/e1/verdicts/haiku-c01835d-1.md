Verification of PR #480 (`audit.sh --base` audits only the change from a ref) against issue #458, at head c01835d6867092776790ffaf88a05e29ee143183. Base: milestone-14. Lock: acceptance/458.1 (the latest of acceptance/458 and acceptance/458.1 on origin). Issue label: risk:high.

Check: `.factory/check.sh .` in the PR's worktree exits 0 and prints CHECK PASSED. This includes test/acceptance/458-*.test.sh and test/audit/*.test.sh.

Criteria and evidence:
1. Changed lines, with the deletion edges: test 458-sections and 458-findings pass. changed_lines() (audit.sh lines 245-259) reads the deletion hunks as the spec says. Pass.
2. Whole changed section, named changed lines: test 458-sections passes (describe() checks the text sent against git show). Pass.
3. No section without a changed line: test 458-sections passes. Pass.
4. Section starts, fences, edge cases: test 458-sections passes, and test/audit/audit-fences.test.sh passes. Pass for the --base path.
5. Unchanged file sends nothing; audit: none without claude: test 458-files passes, and a probe on the PR head printed `audit: none`, exit 0, with no claude call. Conflicts with criterion 11 for a missing case file: see finding 2.
6. File not at ref: each line is changed: test 458-files passes. Pass.
7. No --case, findings on changed lines only: test 458-findings passes. Pass.
8. --case base sections: test 458-case passes. Pass.
9. --case, unchanged-line findings: test 458-case passes. Pass.
10. Output form and exit 1: tests 458-findings and 458-case pass. Pass.
11. Exit 2 cases with --base: tests 458-errors pass for the listed causes. The no-merge-base case fails: finding 1.
12. Without --base, same as milestone-14: fails: finding 3.
13. Git Bash on Windows: test 458-git-bash passes with a stand-in cygpath. Not run on Windows. See notes.

Findings:
1. Criterion 11, no merge base. Probe: a repo with an orphan ref `other` that shares no history with HEAD, and skill.md at both.
   - `bash skills/audit/tools/audit.sh --base other skill.md` prints `audit.sh: git can't diff <sha>...HEAD for skill.md` and exits 2. The error names a commit id, not the ref that the caller gave, and it doesn't say to fetch more history.
   - `bash skills/audit/tools/audit.sh --base other newf.md`, where newf.md is not at `other`, exits 0 and sends the file with no error. The criterion needs exit 2 here too.
   - File: skills/audit/tools/audit.sh, changed_lines() lines 245-251 and changed_parts() lines 275 and 291-292. No test in test/acceptance/458-* or test/audit/ covers this case.
2. Criteria 5 and 11 conflict. With `--base HEAD --case missing.md skill.md`, where skill.md is unchanged and claude is on PATH, criterion 5 says audit: none and exit 0, and criterion 11 says exit 2 for a case file that doesn't exist. The PR gives exit 2 (the case is read at audit.sh line 329, before the check at line 338). The same happens for a case file with no sections. The owner must say which criterion holds.
3. Criterion 12, without --base. The PR moved the fence rule into unfenced() (audit.sh lines 137-156), which section() now uses (line 159). A case file whose State holds "```md", "x", "```bash", "y", "```" and then "## Criterion": milestone-14's audit.sh exits 2 ("no ## Criterion section"). The PR's audit.sh sends the criterion and exits 0. The usage message at line 187 also changed. The PR changes what the no---base path does, which the criterion forbids.
4. Amendment acceptance/458.1 adds assertions for two choices: a heading that occurs more than once, and a --case run with no base section (refs/factory/locks/acceptance/458.1, test/acceptance/458-case.test.sh). The lock comment says the choices are taken as factory-choice, but the PR body has no factory-choice: line (its body is "Closes #458"). An amendment that adds choice assertions is fine only with that line.

factory-cause: code
factory-cause: criterion
factory-cause: code
factory-cause: test
factory-verdict: fail c01835d6867092776790ffaf88a05e29ee143183 acceptance/458.1

Notes for the owner
- audit.sh line 465 picks the first place of the finding's words when the model gives no line number. When the words are on both an unchanged line and a changed line, the finding can be dropped. No criterion names this case.
- Criterion 13 is checked only by a test with a stand-in cygpath. It has not run on Windows.
- test/audit/audit-fences.test.sh asserts the new fence rule for case files, which is the change in finding 3. Decide whether that rule should apply to case files before the next round.
