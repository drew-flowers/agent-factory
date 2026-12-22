## Verdict for #458: fail

`.factory/check.sh .` at `c01835d`: CHECK PASSED. The faults below are outside what its tests cover.

### Criteria

Numbered in the issue's order. Probes ran in throwaway repos with a fake `claude` and `GIT_CONFIG_GLOBAL=/dev/null`.

| # | Criterion | Result | Evidence |
|---|---|---|---|
| 1 | What a changed line is | **not met** | Finding A |
| 2 | Whole section, changed lines named | met, apart from finding A | `458-sections.test.sh` |
| 3 | No section without a changed line | met, apart from finding A | `458-sections.test.sh` |
| 4 | Where sections start and end | met | `458-sections.test.sh`, `audit-fences.test.sh` |
| 5 | Unchanged file; `audit: none`, exit 0, no `claude` | **not met** | Findings C and D |
| 6 | File not at `<ref>` | met | `458-files.test.sh` |
| 7 | Without `--case`, only changed lines | met, apart from finding A | `458-findings.test.sh` |
| 8 | Second call with the base sections | met | `458-case.test.sh` |
| 9 | Findings on unchanged lines with a case | met | `458-case.test.sh` |
| 10 | Form of a finding | met | `458-findings.test.sh` |
| 11 | Exit 2 causes | met as written; conflicts with 5 | `458-errors.test.sh`, finding C |
| 12 | Without `--base`, as before | **not met** | Finding B |
| 13 | Git Bash paths | met | `458-git-bash.test.sh` |

### Findings

**A. A user's git settings turn unchanged lines into changed lines** (`skills/audit/tools/audit.sh:249`). Criteria 1 and 7.

Lines 2 and 6 of `f.md` are changed. The reader answers with a finding on line 4, which is unchanged.

```
$ audit.sh --base base f.md
audit: none                       # Changed lines: 2, 6
$ git config diff.interHunkContext 10; audit.sh --base base f.md
audit: finding f.md:4: "Stop when you like": why    # exit 1; Changed lines: 2, 3, 4, 5, 6
$ GIT_DIFF_OPTS=--unified=3 audit.sh --base base f.md
audit: finding f.md:4: "Stop when you like": why    # exit 1; Changed lines: 1, 2, 3, 4, 5, 6
```

`--unified=0` does not override `diff.interHunkContext` or `GIT_DIFF_OPTS`. A PR would then be blocked for an old trap.

**B. `--case` without `--base` behaves differently from `milestone-14`** (`skills/audit/tools/audit.sh:137-159`). Criterion 12, and Out of scope.

The last commit changed the rule that closes a fence, and case files are parsed with the same function. `fc.md` has, inside `## State`, a fence opened by ```` ```md ````, then a line ```` ```bash ````, then one ```` ``` ````, followed by `## Criterion`.

```
milestone-14: audit.sh --case fc.md p.md -> exit 2, the case file has no "## Criterion" section with text in it
this PR:      audit.sh --case fc.md p.md -> exit 0, audit: none
```

`458-no-base.test.sh` passes because it has no such case file. The last part of `test/audit/audit-fences.test.sh` asserts the new behaviour.

**C. Criteria 5 and 11 give different results for one input** (`audit.sh:337-338`, `test/acceptance/458-errors.test.sh:72-75`).

No named file has a changed line, and `claude` is not on `PATH`. Criterion 5 says `audit: none`, exit 0. Criterion 11 says exit 2.

```
$ audit.sh --base base k.md          -> audit.sh: claude isn't on PATH, exit 2
$ audit.sh --base base --case nope.md k.md -> the case file doesn't exist, exit 2
```

The code and the locked test took exit 2, and the PR body has no line that records it. The builder should escalate this or get the criteria settled.

**D. Criteria 5 and 6 give different results for one input** (`audit.sh:292`).

`<ref>` deleted `k.md` after the branch point, and `HEAD` did not change it. `git diff base...HEAD -- k.md` is empty, so criterion 5 says to send nothing. The file is not at `<ref>`, so criterion 6 says every line is changed. The run sent the file with `Changed lines: 1, 2`.

**E. The amendment `acceptance/458.1` has no `factory-choice:` line in the PR body.** The body is only `Closes #458`. The amendment adds assertions for two cases that the criterion's words don't give (repeated heading lines; no base section, so no second call). The lock comment calls them a factory-choice, but an amendment is fine only when a `factory-choice:` line of the PR body gives the case. It removes and weakens no assertion.

factory-cause: code
factory-cause: code
factory-cause: criterion
factory-cause: criterion
factory-cause: test

### Old faults

None found.

### Probed, so the next round need not repeat it

- `check.sh`; kinds of probe: equalities (without `--base`, Git Bash, exit 2 causes), conflicting criteria, criteria against specs, closed lists, knock-ons. No example or budget criteria, no skipped refusals, no other open issue in the milestone.
- Refs: trailing newline (exit 2), `@`, `base^0` (resolve). `458-errors.test.sh` also covers empty, spaced, leading dash, non-UTF-8, very long, blob and tree refs.
- Files: CRLF, NUL and control bytes (no fault seen), `.gitattributes` `-diff` (no fault), a symlink (note below). An unreadable file was not probed (the run was as root).
- No skill text changed, and no `factory-criterion-narrowed:` line.

### Notes for the owner

- A symlinked `.md` file: with `--base`, the text sent is the link's target path (`f.md`), and the run says `audit: none`. Without `--base`, the target's text is sent. The repo has no symlinked Markdown file.
- Criterion 12 says "prints what it does" before; the usage message now names `--base`, and `458-no-base.test.sh` exempts it.
- `458-no-base.test.sh` compares against a frozen copy of the old `audit.sh` (`458-audit-before.sh`). After the merge, any intended change to the output or prompt without `--base` will need an amendment of this lock.
- Closed lists, from reading the code: `--base` also exits 2 when git can't diff `<ref>...HEAD` (`audit.sh:251`, such as with no common ancestor). Criterion 11 doesn't list that cause.

factory-verdict: fail c01835d6867092776790ffaf88a05e29ee143183 acceptance/458.1

---
_Generated by [Claude Code](https://claude.ai/code/session_01HBu7rsqUWQgjxLqh3QUPM1)_
