# Verification of #332 against #322

`.factory/check.sh .` on `e7b8b9a`: `CHECK PASSED`, exit 0. The probes ran `.claude/hooks/lock-acceptance.sh` of the head in a throwaway git repo, on branch `issue-7-x` with `ACCEPTANCE_DIR=test/acceptance` and the tag `acceptance/7`. The same probes ran on the base's copy of the hook.

## Criteria

1. **Write or Edit on a locked test is blocked, and the message names the file: not met for some file names.** The block works for each path form probed: absolute, relative, `./`, `..`, `//`, and a checkout reached through a symbolic link. The message is wrong for some names: finding 3.
2. **A file that no lock holds is allowed: not met.** `src/a.sh`, `test/acceptance2/x.sh` and `test/acceptance/../../src/a.sh` are allowed. A new file in `ACCEPTANCE_DIR` is blocked: finding 1.
3. **Each Bash command is allowed: met.** `rm`, `sed -i`, `>`, `git tag -d acceptance/7` and a heredoc that names a lock each exit 0. The first four exit 2 on the base.
4. **Input that isn't JSON, or no locks, is allowed: not met for input that isn't JSON.** No lock tag, plain text, empty input, truncated JSON, a raw NUL and bytes that aren't UTF-8 each exit 0. Other input that isn't JSON is blocked: finding 2.
5. **The hook after `setup.sh` is the same as the template: met.** `322-hook-same-after-setup` runs `setup.sh` and compares the files with `cmp`. It passes. The repo's own copy is also the same as the template.

## Findings

**1. The hook blocks a file that no lock holds (criterion 2, cause `code`).** `.claude/hooks/lock-acceptance.sh:81-82`, and the same lines of the template. The hook blocks each path below `ACCEPTANCE_DIR`, and never reads which files the lock tag holds. `git ls-tree -r --name-only acceptance/7 -- test/acceptance` doesn't list either file below, and the message wrongly calls each one a locked test:

```
Write test/acceptance/7-new.test.sh -> exit 2, "Blocked: test/acceptance/7-new.test.sh is a locked test."
Edit  test/acceptance/helper.sh     -> exit 2, "Blocked: test/acceptance/helper.sh is a locked test."
```

The base blocks these too, but the fault makes the PR fail its own criterion, so it is a finding of this PR.

**2. The hook blocks input that isn't JSON (criterion 4, cause `code`).** `.claude/hooks/lock-acceptance.sh:10-28`. `is_object` only counts brackets, without matching their kinds, and doesn't check the rest of the syntax. Each input below is a Write call on the locked test with one change. Python's `json.loads` rejects each one, and the hook exits 2 on each one:

- a missing comma between two members
- a trailing comma: `...},}`
- mismatched brackets: `...]]` in place of `...}}`
- a bare word: `{foo "cwd": ...`
- a missing colon after `"tool_input"`
- a bad escape in a string: `"\q"`
- a raw newline in a string
- a raw tab in a string

**3. The message doesn't name the locked file when JSON escapes a character of its name (criterion 1, cause `code`).** `.claude/hooks/lock-acceptance.sh:30-34`. The hook reads the path without decoding the JSON string. Both files are in the lock, and both calls exit 2:

```
test/acceptance/7"q.test.sh                     -> "Blocked: test/acceptance/7 is a locked test."
test/acceptance/7 é.test.sh, sent as "\u00e9"   -> "Blocked: test/acceptance/7 /u00e9.test.sh is a locked test."
```

**4. The locked test of criterion 2 is weak (cause `test`).** `test/acceptance/322-hook-allows-unlocked-file.test.sh:12`. No path in its list is a file inside `ACCEPTANCE_DIR` that the lock doesn't hold, so it passes with finding 1 present.

**5. The locked test of criterion 4 is weak (cause `test`).** `test/acceptance/322-hook-fails-open.test.sh:11`. Its list has no malformed input with balanced brackets and quotes, so it passes with finding 2 present.

## Probed

- **Equalities:** criterion 5, as above. No contradiction with a locked test.
- **Conflicting criteria, Criteria against specs:** no contradiction. `docs/specs/test-lock.md` and ADR 0040 both say that the hook protects "a locked test".
- **Closed lists:** the causes for an allowed call. The code also allows a call while an amendment is open, which was so before this PR.
- **Example inputs, Skipped refusals, Later issues, Run the example:** nothing to probe. The issue has no example or budget criterion, adds no way to change the state, and is the only open issue of the milestone.
- **Knock-ons:** no line of the specs or the skills still says that the hook reads shell commands.
- **Hostile inputs:** NUL, control characters, invalid UTF-8, a 3 MB Write (1.9 s, exit 2), content that quotes a locked path, CRLF in the config, and `ACCEPTANCE_DIR` with a trailing slash, `./`, `//`, a leading space and an empty value.
- **Amendments, `factory-choice:` and `factory-criterion-narrowed:` lines:** none.

## Old faults

- With `ACCEPTANCE_DIR=./test/acceptance` or `ACCEPTANCE_DIR=test//acceptance`, the hook allows a Write on the locked test. The base does the same.

## Notes for the owner

- `docs/specs/merge-gate.md:46` says that the gate refuses a PR that changes a test in `ACCEPTANCE_DIR` that its issue's locks don't hold. So after the fix of finding 1, a builder that adds such a test learns it at the gate, not from the hook. Criterion 2 asks for that.
- A path through a symbolic link inside the repo, such as `src/ln/7-a.test.sh` with `src/ln` pointing to `test/acceptance`, gets past the hook, as on the base. The gate still judges the file.
- The hook also judges `MultiEdit` and `NotebookEdit`, as the base does. ADR 0040 and the issue name only Write and Edit.
- `.claude/settings.json` still runs the hook on Bash and PowerShell calls, where it now always exits 0. The locked test `266-settings-hook-unchanged` pins that matcher.
- GitHub gave no answer (404) for the check runs of this commit, so this verdict says nothing about CI.

factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: test
factory-cause: test

factory-verdict: fail e7b8b9a9f42fd3d3ed6e0c9b935f72994e83e770 acceptance/322
