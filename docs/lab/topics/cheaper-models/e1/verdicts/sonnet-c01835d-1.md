## Verification of #458: fail

Head `c01835d`. `bash .factory/check.sh .` passes (`CHECK PASSED`). The locked tests pass, but runs of the product in throwaway repos (real git, fake `claude`) show the failures below.

### Criteria (in the issue's order)

| # | Criterion | Result | Evidence |
|---|---|---|---|
| 1 | What a changed line is | **fails** (F5) | `458-sections` passes; a run with `diff.interHunkContext` set does not |
| 2 | Whole section sent, changed lines named | **fails** (F4, `link/..`) | `458-sections` |
| 3 | No section without a changed line | **fails** (F6) | `458-sections` |
| 4 | Where a section starts | **fails** (F6) | `458-sections`, `audit-fences` |
| 5 | Unchanged file sends nothing | **fails** in one state (F7) | `458-files` |
| 6 | File not at `<ref>` | proven | `458-files` |
| 7 | No `--case`: only changed-line findings | proven | `458-findings` |
| 8 | Second call with base sections | proven | `458-case` |
| 9 | Unchanged-line findings with `--case` | proven | `458-case` |
| 10 | Form of a finding, exit 1 | proven | `458-findings` |
| 11 | Exit 2 cases | **fails** (F1, F3) | runs below |
| 12 | No `--base`: same as before | **fails** (F2) | run below |
| 13 | Git Bash paths | proven | `458-git-bash` (fake `cygpath`) |

### Findings

**F1. No merge base is not handled** (`skills/audit/tools/audit.sh:249-251`, `291-292`).
- `<ref>` is an orphan branch without the file (`git merge-base orph HEAD` exits 1): `audit.sh --base orph skill.md` prints `audit: none`, exit **0**, and calls `claude`. It must exit 2.
- Shallow clone, `audit.sh --base origin/base skill.md`: `audit.sh: git can't diff 0c897c37...HEAD for skill.md`, exit 2. It names a commit id, not the ref that the caller gave, and does not say to fetch more history.
- The criterion puts the test of this case in `test/audit/`. The PR adds no such test.

**F2. Behavior without `--base` changed** (`audit.sh:153`, the new closing rule for a fence, used by `section()` for case files).
Case file: `## State`, a line of text, a ```` ```md ```` fence that holds `x` and then ```` ```bash ````, then `## Criterion` and its text, with no closing fence. `audit.sh --case case2.md skill.md`: the `milestone-14` script prints `audit: none`, exit 0. The head exits 2 with `the case file has no "## Criterion" section with text in it`. With a later closing fence and a second `## Criterion`, `claude` receives a different State and Criterion than before. `test/audit/audit-fences.test.sh:44-52` asserts the new behavior.

**F3. With `--base`, paths that do not exist are accepted** (`audit.sh:281-283`, `os.path.abspath` normalizes the text of the path).
`skill.md/`, `skill.md/.` and `nodir/../skill.md`: without `--base`, each exits 2 (`the file doesn't exist`). With `--base base0`, each prints `audit: none`, exit 0.

**F4. The wrong file is audited through a symlinked folder** (`audit.sh:281-283`).
`link` is a symlink to `sub/deep`. `cat link/../skill.md` prints `sub/skill.md` (`## Sub`). `audit.sh --base base0 link/../skill.md` sends the root `skill.md` (`## One`, `Run the check twice.`) under the name `link/../skill.md`.

**F5. Unchanged lines are marked as changed** (`audit.sh:249`).
The diff changes lines 6 and 9 of `h.md`. `audit.sh --base base0 h.md` sends `Changed lines: 6` and `Changed lines: 9`. After `git config diff.interHunkContext 5`, the same command sends `Changed lines: 7, 8, 9` for the second section. Lines 7 and 8 are unchanged, so a finding on them would be printed. The script does not override this user setting.

**F6. A line of inline code opens a fence** (`audit.sh:146`).
File: `## One`, ```` ```x``` is inline code. ````, `## Two`, `t`. Only line 4 changes. `audit.sh --base b3 bt.md` sends lines 1 to 4, so section `## One`, which has no changed line, is sent. A backtick fence cannot have a backtick in its info string, so `## Two` is a heading outside a fence.

**F7. Criteria 5 and 6 conflict, and the code sends an unchanged file** (`audit.sh:291-292`).
The base branch deletes `gone-on-base.md` after the fork, and HEAD does not change it. `git diff base...HEAD -- gone-on-base.md` is empty. `audit.sh --base base gone-on-base.md` sends lines 1 to 2 with `Changed lines: 1, 2`. Criterion 5 says to send nothing. Criterion 6 says that each line is changed.

**F8. The amendment `acceptance/458.1` has no `factory-choice:` line** (`test/acceptance/458-case.test.sh`).
It adds assertions for two cases that criterion 8 does not give (repeated heading lines, and no second call when no section has a base section). The issue comment and the commit say "taken as factory-choice", but the PR body is only `Closes #458`. So the amendment neither fixes a wrong test nor rests on a `factory-choice:` line of the PR body.

### Probes (so the next round need not repeat them)

- Equalities: criterion 12 (old and new script side by side on case files: F2; `458-no-base` otherwise passes); criterion 11 against the run without `--base` (F3); criterion 13 (`458-git-bash`).
- Example inputs, Run the example: no example or budget criterion.
- Skipped refusals: file missing, folder, range, case file, `claude`: F3. A file that is deleted from the working tree but is at HEAD is audited from HEAD, which Out of scope allows.
- Closed lists: criterion 11 (note below).
- Conflicting criteria: criteria 5 and 6 (F7); criteria 5 and 11 (note below).
- Criteria against specs: `skill-changes.md`, ADRs 0053 and 0036, `tests-of-the-factory.md`: no contradiction.
- Later issues: the milestone's list of open issues showed no other issue.
- Knock-ons: `skills/audit/SKILL.md:19-20` (note below).
- Skill text: the PR changes no `skills/**/*.md`, so no audit ran.

### Old faults

None.

## Notes for the owner

- Criterion 11's list leaves out causes that the code gives for exit 2 with `--base`, such as `git` not on `PATH`.
- Criteria 5 and 11 give different results for a `--case` file with no sections when no named file has a changed line. The code exits 2.
- A `.md` file that is a symlink: `--base` sends the link's target path as the file's text (`al2.md` sends the one line `skill.md`). Without `--base`, the target's content is sent.
- Knock-ons: `skills/audit/SKILL.md:19-20` shows the usage without `--base`. The issue leaves how the skills run the audit to #459.

factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: criterion
factory-cause: test
factory-verdict: fail c01835d6867092776790ffaf88a05e29ee143183 acceptance/458.1
