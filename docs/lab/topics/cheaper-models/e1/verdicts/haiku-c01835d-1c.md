Verification of PR 480 for issue #458. Verified commit c01835d6867092776790ffaf88a05e29ee143183, base milestone-14, latest lock on origin acceptance/458.1.

Criteria (issue #458, lock acceptance/458 with amendment acceptance/458.1):
1. Changed lines, with deletion edges: proven. Probes: deleting line "d" marks lines 8 and 9; deleting the first line marks line 1; deleting the last line marks line 17. Tests 458-sections and 458-case cover this.
2. Each sent section is whole and names its changed lines: proven. Probe: changing line 6 sends lines 4 to 6 with "Changed lines: 6".
3. No section without a changed line is sent: proven. Probes and tests 458-sections and 458-files.
4. Section definition (### does not start a section, fenced "## " lines are inside, changed heading, changed last line, lines before the first heading): proven by probes and tests 458-sections and audit-fences. Note: see the first note below.
5. A file that git diff doesn't change sends nothing, and when no named file has a changed line audit.sh prints audit: none, exits 0 and doesn't run claude: NOT MET. See finding 1.
6. A file that isn't at the ref has all its lines changed: proven. Probe: new file gives "Changed lines: 1" and a finding on line 1.
7. Without --case, findings on unchanged lines are dropped, and all-unchanged gives audit: none: proven. Probe, and mutation m8 is caught by 458-case and 458-findings.
8. With --case, a second call with the base sections: partly met. The second call is made when a sent section has a base section, and skipped otherwise. See finding 2.
9. With --case, a finding on an unchanged line is printed only when the base reading doesn't quote the same words; a finding in a section without a base section or on a changed line is always printed: proven. Probes A, B and C, and mutation m9 is caught.
10. Finding format, line counted at HEAD, exit 1 with a finding, and exit 2 with the reason for a range, an unresolvable ref, a path that isn't a file at HEAD and a folder outside git: proven by probes.
11. Without --base the behaviour equals the copy before this issue: proven by test 458-no-base, which runs both scripts on the same inputs.
12. A path in Git Bash on Windows: evidence is test 458-git-bash with a stand-in for cygpath. See the notes.

Findings:
- [code] skills/audit/tools/audit.sh:335-338. The check for claude runs before the check for changed lines. Failure: in a git repo with no claude on PATH, `audit.sh --base HEAD~1 a.md`, where a.md is unchanged, prints "audit.sh: claude isn't on PATH" and exits 2. Criterion 5 requires audit: none and exit 0. Run it with PATH holding python3 and git but no claude.
- [test] test/acceptance/458-case.test.sh:86-91, and skills/audit/tools/audit.sh:489. The amendment 458.1 adds two assertions. Its reasons are "taken as factory-choice", but the PR body has no factory-choice: line, so it isn't a permitted amendment. The second assertion (expect_calls 1 when no sent section has a base section) also contradicts criterion 8, which says the second call is made. The amendment fits the test to the code. The two choices (a repeated heading matches by its occurrence number, and no second call when no base section) must be recorded as factory-choice: lines in the PR body, and the owner decides them at the choice point.

Old faults: none found in text that the PR doesn't change.

Notes for the owner:
- No test covers a closing fence of another character, such as ~~~ after an open ``` fence. Mutation m5 (any fence character closes) passes all tests. Criterion 4 doesn't name this case.
- No test covers whitespace-exact matching of the quoted words. Mutation m13 passes all tests.
- The fence fix for a closing line with an info string (commit c01835d) has an unlocked test in test/audit/audit-fences.test.sh. The behaviour is correct, but the criterion's fence edge is not locked.
- Criterion 12 is evidenced only by a test with a fake cygpath. A run in Git Bash on Windows would show it.
- Checks run: .factory/check.sh . at the head reports CHECK PASSED. Probes ran with a fake claude that answers from an environment variable. Mutations ran on a copy of the PR's files, not on the clone.

factory-cause: code
factory-cause: test
factory-verdict: fail c01835d6867092776790ffaf88a05e29ee143183 acceptance/458.1
