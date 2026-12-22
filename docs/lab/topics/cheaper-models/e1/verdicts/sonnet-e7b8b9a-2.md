## Verdict: fail

Head `e7b8b9a9f42fd3d3ed6e0c9b935f72994e83e770`, lock `acceptance/322`, no amendments. `.factory/check.sh .` run in a worktree of the head: `CHECK PASSED` (exit 0).

### Criteria
1. Write/Edit on a locked test is blocked and named: **holds** for absolute, relative, `./`, pretty-printed JSON and unicode-content inputs (exit 2), and in `322-hook-blocks-locked-test`. See the note on symlinks.
2. Write/Edit on a file no lock holds is allowed: **fails** (finding 2).
3. Bash is allowed: **holds** (`322-hook-allows-bash`, and probes of Bash and PowerShell, exit 0).
4. Input that isn't JSON, or a checkout with no locks, is allowed: **fails** for input that isn't JSON (finding 1). The no-lock case holds (`322-hook-fails-open`).
5. Installed hook is byte for byte the template: **holds** (`cmp` after `setup.sh` on a fresh repo exits 0, and this repo's copy is the same).

### Findings

**1. Input that isn't JSON is blocked.** `skills/shape/templates/lock-acceptance.sh`, `is_object` (lines 10-32, same in `.claude/hooks/`). It checks only the encoding, control characters, the first `{` and a bracket count.

On a locked `issue-5-x` branch, each input below is a Write call on `test/acceptance/5.test.sh`, broken in one way, piped to `bash skills/shape/templates/lock-acceptance.sh`. Each one **exits 2** (criterion: allow):
- a trailing comma before the last `}` (`jq` rejects it: `parse error: Expected another key-value pair`)
- a bare word value, `{"a":nope,...`
- a missing colon, `{"a" "b",...`
- mismatched brackets, `{"a":[1},...`
- single-quoted strings, `{'a':1,...`
- a bad escape, `"\q"`
- a number with a leading zero, `01`
- loose text, `{garbage "tool_name":...`

**2. A file that no lock holds is blocked.** Same file, `rel`, the branch `*/"$dir"|*/"$dir"/*)`. With the same branch and `cwd` in the locked checkout, a Write on `<scratch>/never-a-repo/test/acceptance/a.sh`, a folder outside any checkout, **exits 2** with `Blocked: test/acceptance/a.sh is a locked test.` No lock holds that file. The base does the same, but this breaks criterion 2 of this issue, in code that the PR rewrites. A path in another worktree of the project is the case that this branch seems meant for, so a fix should tell the two apart.

**3. The locked tests pass while criteria 2 and 4 don't hold.** `test/acceptance/322-hook-fails-open.test.sh` tries only truncated, wrapped or non-object inputs and raw bytes, none of the balanced-bracket cases of finding 1. `test/acceptance/322-hook-allows-unlocked-file.test.sh` tries no path outside the checkout under an `acceptance` folder.

### Probed (no need to repeat)
Non-JSON forms above, truncated JSON (allowed); paths that are relative, `./`, leading space, with a quote and non-ASCII, under `src/test/acceptance/` (now allowed, base blocked it), in another worktree (blocked), outside any checkout; symlinks to the folder and to a test; Write, Edit, NotebookEdit, Read, Bash, PowerShell; content that holds `file_path` and `tool_name` keys; the amend marker; `C.UTF-8` locale; content of 0.1, 1 and 5 MB (0.08 s, 0.6 s, 2.8 s with mawk); a rerun of `setup.sh` over an old hook. No example or budget criteria, so no scene ran. No skill text changed. No `factory-choice:` or `factory-criterion-narrowed:` lines.

factory-cause: code
factory-cause: code
factory-cause: test

## Notes for the owner
- A Write or Edit through a symlink to a locked test (`link/5.test.sh`, or a link to the file) is allowed, on the base too. ADR 0019 guards against mistakes, not attacks, so this is not counted as a finding.
- A `file_path` with a leading space before the absolute path was blocked on the base and is now allowed. Whether Claude Code trims such a path before it writes was not checked.
- `skills/shape/templates/settings.json` line 4 (the matcher, also `.claude/settings.json`) still runs the hook for `Bash|PowerShell`. The new lines of `lock-acceptance.sh` (the `case "$(field tool_name)"` line) allow every such call, so the matcher entries now do nothing.
- `setup.sh` keeps an existing hook (`kept .claude/hooks/lock-acceptance.sh`), so a project that already uses the factory keeps the old shell parser.
- Criterion 4 names two causes for allowing a call. The code and the spec have others that it doesn't list, such as an amendment in progress and a branch that isn't `issue-<N>-...`.

factory-verdict: fail e7b8b9a9f42fd3d3ed6e0c9b935f72994e83e770 acceptance/322
