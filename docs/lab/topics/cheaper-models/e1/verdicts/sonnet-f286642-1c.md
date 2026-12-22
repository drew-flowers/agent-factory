## Verdict: fail

`bash .factory/check.sh .` at f28664282535cfaf3b2019feb725c823ca2c881c printed `CHECK PASSED` (rc=0). `test/acceptance` equals the lock `acceptance/458.1`.

### Findings

**1. Criterion 4: a line `## x` inside a fenced block starts a section.** `skills/audit/tools/audit.sh`, `unfenced()` (used by `sections()`). A line with an info string closes the fence. In CommonMark it is content. File `f.md`: `## A`, ```` ``` ````, ```` ```bash ````, `## x`, `new` (the changed line), ```` ``` ````, `## B`, `b`. `audit.sh --base base f.md` sent:

```
## The file f.md, lines 4 to 8
Changed lines: 5
## x
new
...
```
The section `## A` (lines 1-6) holds the changed line, and was not sent whole (criteria 2 and 4).

**2. Criterion 3: sections with no changed line are sent.** Same function. A line such as ```` ```x``` is inline code. ```` opens a fence, although a backtick fence cannot have a backtick in its info string. File `i.md`: `## A`, that line, `text`, `## B`, `new b` (the only changed line), `## C`, `c`. The run sent `lines 1 to 7`, which includes `## A` and `## C`.

**3. Criterion 5 against criterion 10.** With a named file that has no changed line and no `claude` on `PATH`, `audit.sh --base base same.md` printed `audit.sh: claude isn't on PATH`, rc=2. Criterion 5 gives `audit: none`, exit 0. Criterion 10 gives exit 2. A missing `--case` file with no changed line also gives rc=2. `test/acceptance/458-errors.test.sh` lines 72-75 lock the exit 2. No `factory-decision:` or `factory-choice:` records this.

**4. Criterion 11: the output without `--base` differs from `milestone-14`.** `audit.sh` with no argument:
- head: `audit.sh: usage: audit.sh [--base <ref>] [--case <case file>] [--] <file>[:<from>-<to>]...`
- `milestone-14`: `audit.sh: usage: audit.sh [--case <case file>] [--] <file>[:<from>-<to>]...`

`test/acceptance/458-no-base.test.sh` makes an exception for this that the criterion does not give.

**5. The amendment `acceptance/458.1` has no `factory-choice:` line.** It adds assertions to `test/acceptance/458-case.test.sh` for two choices (repeated heading lines; no second call when no sent section has a base section). The commit message and the `factory-lock:` comment call them `factory-choice`, but the PR body is only `Closes #458`. The amendment fixes no wrong test, so it needs those lines in the PR body. It removes and weakens no assertion. The second choice also departs from the words of criterion 8 ("it makes a second call").

### Criteria

| # | Result | Evidence |
|---|---|---|
| 1 changed lines | proven | `458-sections.test.sh` |
| 2 whole section, lines named | not met in the finding 1 state | `458-sections.test.sh`, run of `f.md` |
| 3 no other section | not met | run of `i.md` |
| 4 section bounds | not met | run of `f.md` |
| 5 unchanged file | not met with no `claude` | `458-files.test.sh`, run of `same.md` |
| 6 file not at `<ref>` | proven | `458-files.test.sh` |
| 7 findings filtered | proven, see the first note | `458-findings.test.sh` |
| 8 second call with base sections | proven, with the choices of finding 5 | `458-case.test.sh` |
| 9 unchanged-line findings, output form | proven | `458-case.test.sh`, `458-findings.test.sh` |
| 10 exit 2 | proven | `458-errors.test.sh` |
| 11 no `--base` | not met for the usage message | `458-no-base.test.sh`, run above |
| 12 Git Bash | proven with the fake `cygpath` | `458-git-bash.test.sh` |

Probed: equalities (11, 12), closed lists (10), conflicting criteria, criteria against `skill-changes.md` and ADR 0053, knock-ons, fences in `sections()`, two files with the same words, a ref with no common history. There are no `Example:` or budget criteria, and no other open issue in the milestone that the list returned. The PR changes no skill text.

### Old faults
None.

### Notes for the owner
- A finding can be dropped silently. The answer format names no file. `one.md` and `two.md` both hold `Stop when you like.` on line 2, changed only in `two.md`. With `audit.sh --base base one.md two.md` and a fake reader that answers `2 | 2 | "Stop when you like." | w`, the output was `audit: none`, because the finding went to `one.md:2`. With `two.md` alone it was printed. Preferring a changed line among the matching places would avoid this.
- Criterion 10 lists no cause for a `<ref>` with no common history with `HEAD`. The run exits 2 with `git can't diff <sha>...HEAD for same.md`.
- `test/acceptance/458-no-base.test.sh` compares with a frozen copy of the old script (`458-audit-before.sh`). A later issue that changes the prompt or the output without `--base` will fail this locked test.

factory-cause: code
factory-cause: code
factory-cause: criterion
factory-cause: criterion
factory-cause: test
factory-verdict: fail f28664282535cfaf3b2019feb725c823ca2c881c acceptance/458.1
