## Verification of #458 at c01835d

`bash .factory/check.sh .` in a worktree of the head: CHECK PASSED, exit 0. The `458-*` test files at the head are the same as at `acceptance/458.1`. The PR changes no skill Markdown, so no `audit.sh` reading applies.

### Criteria

| Criterion | Evidence | Result |
| --- | --- | --- |
| 1. Changed lines | `458-sections.test.sh`; own run with `diff.interHunkContext` | **not met** (finding 2) |
| 2. Whole section sent, lines named | `458-sections.test.sh` | proven for the states tested |
| 3. No section without a changed line | `458-sections.test.sh`; own runs | **not met** (findings 2, 3) |
| 4. Section boundaries | `458-sections.test.sh`; own run | **not met** (finding 3) |
| 5. Unchanged file sends nothing | `458-files.test.sh`; own run | not met in one state (finding 5) |
| 6. File not at `<ref>` | `458-files.test.sh` | proven |
| 7. Findings on changed lines only | `458-findings.test.sh` | proven; broken by finding 2 under that setting |
| 8. Second call with base sections | `458-case.test.sh` | proven |
| 9. Unchanged-line findings with `--case` | `458-case.test.sh` | proven |
| 10. Form of a finding | `458-findings.test.sh`, `458-case.test.sh` | proven |
| 11. Exit 2 causes | `458-errors.test.sh` | proven |
| 12. Without `--base`, as before | `458-no-base.test.sh`; own run | **not met** (finding 1) |
| 13. Git Bash paths | `458-git-bash.test.sh` (fake `cygpath` and `python3`) | proven with the stand-ins |

### Findings

**1. Without `--base`, a case file is read differently from `milestone-14`** (`skills/audit/tools/audit.sh:137-156`, cause: code). The new fence rule in `unfenced` also changes `section()`, which reads case files. Case file:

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

`audit.sh --case case.md t.md`, with a fake `claude` that answers `none`:

- `milestone-14`: `audit.sh: the case file has no "## Criterion" section with text in it: case.md`, exit 2
- this head: `audit: none`, exit 0

Criterion 12 requires the same output. `test/audit/audit-fences.test.sh:47-53` asserts the new behaviour. `458-no-base.test.sh` has no such input.

**2. A user's `diff.interHunkContext` makes unchanged lines "changed"** (`audit.sh:249`, cause: code). The `git diff` call does not set `--inter-hunk-context=0`. A file has sections `## A`, `## B`, `## C`, and only lines 2 (in A) and 9 (in C) change. The reader answers with a finding on line 6, in B.

- default config: sends A and C, names lines 2 and 9
- `git config diff.interHunkContext 10`: sends A, B and C, names lines `2, 3, 4`, `5, 6, 7`, `8, 9`, prints `audit: finding f.md:6: "b6": old trap.`, exit 1

This breaks criteria 1, 3 and 7: an old trap is reported and would block the PR.

**3. A line that starts with inline triple backticks hides every later `## ` heading** (`audit.sh:146`, cause: code). File: `## A`, then the line `` ```x``` is inline code. ``, `## B`, `b.`, `## C`, `c.`. Only the last line changes. `audit.sh --base base f.md` sends `lines 1 to 6`, with A and B, as one section. A backtick fence cannot have a backtick in its info string, so this line opens no fenced block. This breaks criteria 3 and 4. No Markdown file under `skills/` has such a line today.

**4. The amendment `acceptance/458.1` has no `factory-choice:` line in the PR body** (`test/acceptance/458-case.test.sh:12-16`, cause: test). It adds assertions for two choices (a repeated heading line; no second call when no sent section has a base section). The issue comment and the commit call them `factory-choice`, but the PR body is only `Closes #458`. An amendment that adds assertions is allowed only for a case that a `factory-choice:` line of the PR body gives. It removes and weakens no assertion.

**5. Criteria 5 and 6 conflict when the base deleted the file after the fork** (`audit.sh:291-292`, cause: criterion). `git diff base...HEAD -- f.md` is empty, but `f.md` is not at `base`. Criterion 5 says to send nothing; criterion 6 says each line is changed. The script sends the whole file, `Changed lines: 1, 2`. The owner decides which rule wins.

### Old faults

None found.

### Probed, so the next round need not repeat it

- Equalities: without `--base`, old against new (the locked test, plus finding 1).
- Example inputs and Run the example: no example or budget criterion.
- Skipped refusals: a range, and the file checks that `--base` replaces with reads at `HEAD`.
- Closed lists: exit 2 causes (note below).
- Conflicting criteria and criteria against specs: finding 5 and the notes below.
- Later issues: #458 is the only open issue of milestone 14.
- Knock-ons: `audit.sh` mentions under `skills/` and `docs/specs/`.
- `--base` ref values, refused paths, a file with bytes that are not UTF-8: covered by the locked tests.

### Notes for the owner

- Criterion 11 does not list "no merge base with `<ref>`". The script exits 2 with `git can't diff <sha>...HEAD for f.md`, which is reasonable.
- `skills/audit/SKILL.md:19-20` shows the usage without `--base`. The issue leaves skill use to #459.
- Criterion 12 says "prints what it does on `milestone-14`", but the usage message now names `--base`. `458-no-base.test.sh` allows that difference.

factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: test
factory-cause: criterion
factory-verdict: fail c01835d6867092776790ffaf88a05e29ee143183 acceptance/458.1
