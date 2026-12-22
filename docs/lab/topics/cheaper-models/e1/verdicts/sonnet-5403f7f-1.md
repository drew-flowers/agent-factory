## Verification of #547 at 5403f7f

`.factory/check.sh .` in a worktree of the head: CHECK PASSED (exit 0). The tests under `test/` match the lock `acceptance/547`, which has no amendments. The PR body has no `factory-choice:` or `factory-criterion-narrowed:` line.

### Criteria

1. One line gives `Narrowed criteria: 1` and one item with `#12`, the text and the URL: **proven** by `test/acceptance/547-narrowed.test.sh`, case "one line".
2. Lines in several PRs are counted and ordered by issue, PR and line: **proven** by case "order" (issues 9, 12, 13; PRs 40 and 41 of issue 12; two lines in one body; CRLF).
3. A mark that doesn't start a line gives `Narrowed criteria: 0` and no item: **proven** by case "none".
4. The line and its items come before `### Usage`: **proven** by case "before usage".

### Probed (runs of `counts.sh` with the repo's fake `gh`)

A tab, a backslash, `%s`, a control character and CRLF in the text; an empty text; no space after the mark; a tab, a BOM or capitals before or in the mark; a line in a fenced block; branches `issue-12` and `issue-120-x`; a PR with a null body; an open PR; a milestone with no issues; usage comments with no narrowed line; a failed call for the narrowed lines. Criteria against each other and against `docs/specs/factory.md` and ADRs 0061 and 0026: no conflict found.

### Old faults

None found.

## Notes for the owner

- **A failed call can leave a partial section.** `skills/run-milestone/tools/counts.sh:352` reads the narrowed lines after the script has printed `## Counts` (line 298) and the rest of the section. When that call fails, the script exits 2 with most of the section already on stdout. Its header (line 55) says that on exit 2 it "prints no section". Run with a `gh` that fails only that call: `rc=2`, stdout holds the table, the escalations, the principles and the decisions, and stderr holds `counts.sh: GitHub call failed: GET repos/{owner}/{repo}/pulls?state=all&per_page=100`. No criterion of #547 covers a failed call, so this doesn't change the verdict. The likely fix is to read the lines beside the other calls (lines 137-139).
- **One more read of the same list (`from-first-principles`).** `narrowed_lines` (lines 90-99, added) fetches the pulls list a third time, at the end of the script, apart from the earlier reads at lines 137-138 (`pulls`, `pull_citations`). This placement causes the fault above.
- **Spec not updated.** `docs/specs/factory.md:117-121` ("Causes and counts") lists what the counts hold and doesn't name the narrowed criteria. No criterion or out-of-scope line names these lines. Line 105 of the spec does say that the counts list them.
- **Results that no criterion's condition covers.** An open PR's line is counted. A milestone with no issues gives `Narrowed criteria: 0`. A milestone with usage comments and no narrowed line gives `Narrowed criteria: 0` before `### Usage`. A line in a fenced code block of a PR body is counted.

factory-verdict: pass 5403f7f7998a5f7396de72874a024deca7dd0783 acceptance/547
