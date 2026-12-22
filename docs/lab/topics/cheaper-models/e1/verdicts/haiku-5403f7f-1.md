## Verification of PR #568 (issue #547)

Checked at commit 5403f7f7998a5f7396de72874a024deca7dd0783, against the locked tests `acceptance/547` (no amendments on origin). Base: `milestone-16`.

Check: `bash .factory/check.sh .` passed in the PR's worktree, including `test/acceptance/547-narrowed.test.sh`.

Criteria:
- Example 1 (one line, `#12`): the locked test "one line" passes, and it checks the line, the item, the text and the PR URL.
- Example 2 (two PRs of `#12`, one PR of `#13`, count 3, order): the locked test "order" passes, with five lines in total and two excluded issues. I also ran `counts.sh` in the exact state of the criterion (PR 41 and PR 40 of `#12`, PR 42 of `#13`). It printed `Narrowed criteria: 3`, with the items in order of issue, PR and line.
- Example 3 (no line at the start of a line): the locked test "none" passes, with `Narrowed criteria: 0` and no item.
- Example 4 (the line before `### Usage`): the locked test "before usage" passes.

Findings: none.

factory-verdict: pass 5403f7f7998a5f7396de72874a024deca7dd0783 acceptance/547

Notes for the owner:
- The locked tests for examples 2, 3 and 4 check a larger state than the example names (more lines, an extra indented line, or a usage comment with a narrowed line). The exact state of example 2 was probed by a run, so the criterion is proven. The other two states also match their criteria.
- The PR body has no `factory-criterion-narrowed:` or `factory-choice:` line, so none was judged.
