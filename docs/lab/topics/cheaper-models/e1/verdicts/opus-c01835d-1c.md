# Verification of PR #480 against #458

`.factory/check.sh .` on `c01835d`: exit 0, `CHECK PASSED`. The locked tests in the head are the same as at `acceptance/458.1`. The runs below use the PR's `audit.sh` in a throwaway git repo, with a fake `claude` that saves its input.

## Findings that fail the PR

1. **Without `--base`, `audit.sh` no longer does what it did (criterion 12).** `skills/audit/tools/audit.sh:137-159` (`unfenced`), used by `section` at line 162. The last commit changes how a fence closes in a case file too. With this case file:

   ````
   ## State
   A state.
   ```md
   x
   ```bash
   y
   ```

   ## Criterion
   The reader stops.
   ````

   `audit.sh --case case.md t.md` gives:
   - `milestone-14`: `audit.sh: the case file has no "## Criterion" section with text in it: case.md`, exit 2, no call to `claude`.
   - This PR: `audit: none`, exit 0, one call.

   The new behaviour may be better, but criterion 12 forbids it here. The last block of `test/audit/audit-fences.test.sh` asserts the forbidden behaviour, and `458-no-base.test.sh` has no case file with a nested fence. Keep the old rule for case files, or take the question to step 7 of `work-issue`.

2. **A second section with a repeated heading line is treated as having no base section (criteria 8 and 9).** `audit.sh:240-241` and `491`. The base is `## Ex / Stop when you like. / End.`. `HEAD` adds another `## Ex` section above it and changes the `End.` line. The heading line `## Ex` is at `<ref>`, so criterion 8 gives the section a base section. Both readings quote "Stop when you like", and line 4 is unchanged, so criterion 9 says not to print it. It printed `audit: finding d.md:4: "Stop when you like": head.`, exit 1. So inserting a section with a repeated heading reports an old trap as the PR's.

3. **Unchanged lines are named as changed when git has `diff.interHunkContext` set (criteria 1 and 7).** `audit.sh:248-249` passes `--unified=0` but doesn't override that setting. Lines 2 and 4 of a file change, and line 3 doesn't. With `git config diff.interHunkContext 5`, the message says `Changed lines: 2, 3, 4`, and a finding on line 3 is printed, exit 1. With 0, it says `Changed lines: 2, 4` and prints `audit: none`. Pass `--inter-hunk-context=0`.

4. **A ref with a leading `^` is accepted, and every line becomes a changed line (criterion 11).** `audit.sh:206-212`. `git rev-parse --verify '^base^{commit}'` exits 0 and prints `^<sha>`, which isn't a commit. `audit.sh --base '^base' h.md` then says `Changed lines: 1, 2, 3, 4, 5, 6` for a file with two changed lines, and exits 1 with a finding on an unchanged line. It must exit 2 and name the ref.

5. **The amendment `acceptance/458.1` has no `factory-choice:` line.** Its reason says that its two cases are "taken as factory-choice", but the PR body holds only `Closes #458`. The amendment fixes no wrong test, so it is allowed only for a case that a `factory-choice:` line of the PR body gives. Add a line for each choice (repeated heading lines, and no second call when no sent section has a base section), with the other options and the three tests. It removes and weakens no assertion.

6. **Criteria 5 and 6 contradict each other** for a file that `<ref>` deleted after the branch started and that the PR doesn't change. `git diff base...HEAD -- del.md` is empty, so criterion 5 sends nothing. The file isn't at `<ref>`, so criterion 6 makes each line changed. The code (`audit.sh:292`) follows criterion 6: it sent the file with `Changed lines: 1, 2`. Settle it at step 7 of `work-issue`.

7. **Criteria 5 and 11 contradict each other** when no named file has a changed line and `claude` isn't on `PATH`. Criterion 5 gives `audit: none` and exit 0. Criterion 11 gives exit 2. The code and `458-errors.test.sh` give exit 2 (`audit.sh: claude isn't on PATH`), and no `factory-choice:` line records that. Settle it at step 7 of `work-issue`.

## Criteria

1. Changed lines: **not met**, finding 3. Otherwise shown by `458-sections.test.sh` (additions, replacements, deletions in the middle, at the start and at the end).
2. Whole section sent, changed lines named: proven by `458-sections.test.sh`, which compares the sent text with the file at `HEAD`.
3. No section without a changed line: proven by `458-sections.test.sh`, except through finding 3.
4. Where sections start and end: proven by `458-sections.test.sh` and `audit-fences.test.sh`.
5. Unchanged file: proven by `458-files.test.sh`, except for the states in findings 6 and 7.
6. File not at `<ref>`: proven by `458-files.test.sh`. See finding 6.
7. Findings with no `--case`: **not met** under finding 3. Otherwise proven by `458-findings.test.sh`.
8. Second call with the base sections: **not met** for finding 2. Otherwise proven by `458-case.test.sh`.
9. Findings on unchanged lines with `--case`: **not met** for finding 2. Otherwise proven by `458-case.test.sh`.
10. Form of a finding, line at `HEAD`, exit 1: proven by `458-findings.test.sh`.
11. Exit 2: **not met** for finding 4. The other causes are proven by `458-errors.test.sh`.
12. Unchanged without `--base`: **not met**, finding 1.
13. Git Bash: `458-git-bash.test.sh` passes, with a fake `cygpath` and a fake `python3`. I didn't run it on Windows.

## What I probed

- Kinds of probe: equality (criterion 12, both scripts side by side), closed lists, conflicting criteria, criteria against the named specs and ADRs, skipped refusals, and knock-ons. No criterion starts with `Example:` and none is a budget. #459 returned 404, and #458 is the only open issue of milestone 14, so there was no later issue to compare.
- Refs: `^base`, `base...HEAD`, `base^@`, `--all`, `@{u}`, `HEAD~99`, `-`. All but `^base` exit 2 and name the ref.
- Files: CRLF, NUL and escape bytes, a file missing from the working tree, a symlink, and a name that ends in a range. No fault that breaks a criterion.
- Skill text: the PR changes no skill's Markdown.

## Old faults

None.

## Notes for the owner

- When the quoted words are on both an unchanged and a changed line, and the model gives no line or a wrong one, `audit.sh` takes the first place (`audit.sh:465`). With `--base`, that place can be the unchanged line, so the finding is dropped. Seen with "when you like" on lines 2 (unchanged) and 4 (changed): it printed `audit: none`. This follows the documented line rule, but it can hide a trap that the PR makes.
- A file that is at `HEAD` but missing from the working tree is audited with `--base` and exits 2 without it. Criterion 11's words ask for exit 2, but the issue's Out of scope says that the audit reads the files at `HEAD`, so I don't count it.
- For a symlink, `--base` sends the link's target path as the text, not the file that it points to.
- `skills/audit/SKILL.md` (lines 4, 15 to 23) doesn't mention `--base`. The issue leaves the skills' use of it to #459, which I couldn't read.

factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: test
factory-cause: criterion
factory-cause: criterion

factory-verdict: fail c01835d6867092776790ffaf88a05e29ee143183 acceptance/458.1
