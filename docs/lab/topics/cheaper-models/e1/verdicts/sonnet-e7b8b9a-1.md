## Verification of #322 at e7b8b9a: fail

`.factory/check.sh .` on the head: `CHECK PASSED`, exit 0. No amendments on origin; the lock is `acceptance/322`. The locked tests are unchanged since the lock. The PR changes no skill text.

### Criteria
1. **Write/Edit on a locked test is blocked, message names the file**: holds for absolute, relative, backslash, `..`, subfolder-cwd and symlinked-checkout paths (locked test and runs). Fails for two paths, findings 2 and 4.
2. **Write/Edit on a file no lock holds is allowed**: holds inside the checkout outside `test/acceptance`. Fails for a file outside the checkout, finding 3.
3. **Bash is allowed**: proven (`322-hook-allows-bash.test.sh`, check passed).
4. **Non-JSON input or no locks is allowed**: the no-locks half is proven. The non-JSON half fails, finding 1.
5. **Installed hook is the same as the template**: proven (`322-hook-same-after-setup.test.sh`; `cmp` on the head).

### Findings
All runs are of `skills/shape/templates/lock-acceptance.sh` on branch `issue-5-x` of a throwaway repo `$r` with tag `acceptance/5` and `ACCEPTANCE_DIR=test/acceptance`, with the JSON on stdin.

1. **Input that isn't JSON is blocked** (`lock-acceptance.sh`, `is_object`, which checks only the first `{`, bracket depth and strings).
   `{"tool_name":"Write","tool_input":{"file_path":"$r/test/acceptance/5.test.sh"},"cwd":"$r",}` printed `Blocked: test/acceptance/5.test.sh is a locked test...`, exit 2. `jq .` rejects this input. Also exit 2, with the same fields: bare words after the last value (`... oops}`), two strings with no colon or comma (`"a" "b"`), mismatched brackets (`"a":[}]`), an unquoted value (`"a":nope`), `{ this is not json ...}`, a leading double comma (`{,,`), and a bad escape (`"\q"`). The base also exits 2 for these, but criterion 4 fails on the head.
2. **A locked test reached through a symlink is allowed** (`rel()`, which resolves paths as text only). With `ln -s test/acceptance link`, a Write on `$r/link/5.test.sh` exits 0. A file symlink to the locked test also exits 0, for Write and for Edit. Same on the base.
3. **A file outside every checkout is blocked** (`rel()`, the `*/"$dir"/*` arm). A Write on `/tmp/<new dir>/scratch/test/acceptance/z.sh`, with cwd `$r`, printed `Blocked: test/acceptance/z.sh is a locked test`, exit 2. No lock holds that file. Same on the base.
4. **The message names the wrong file for a locked test with a `"` in its name** (`field()`, `[^"]*`). With `test/acceptance/a"b.test.sh` in the locked commit, an Edit on it exits 2 and prints `Blocked: test/acceptance/a is a locked test`. This is a minor edge.

Test weakness, part of finding 1: `test/acceptance/322-hook-fails-open.test.sh` tries only non-JSON input that doesn't start with `{`, has unbalanced brackets or has raw control or non-UTF-8 bytes. So it passes while criterion 4 fails.

### Probes, so the next round need not repeat them
- Passed: paths relative, absolute, with backslashes, `..`, `./`, `//`, from a subfolder, through a symlinked checkout; pretty-printed JSON; NotebookEdit; two objects and truncated input (now exit 0, base exit 2); `src/test/acceptance/z.sh` (now exit 0, base exit 2); inputs of 100 kB, 1 MB and 5 MB (head 3.1 s at 5 MB, base 1.7 s, one run each).
- Conflicting criteria and criteria against specs: no contradiction found. Examples, property, budget, skipped refusals: none apply. Later issues: milestone 10 has no other open issue.

### Old faults
None.

### Notes for the owner
- `skills/shape/templates/settings.json` (the `matcher` line) and `.claude/settings.json` still run the hook for `Bash|PowerShell`. The PR's header, `lock-acceptance.sh` lines 2 to 3, now says the hook allows every shell command and doesn't read it, so those calls run the hook for nothing (`from-first-principles`).
- The hook also judges `MultiEdit` and `NotebookEdit`. The spec and ADR 0040 name only Write and Edit.
- A new file in `test/acceptance` is blocked. No lock holds it, but `merge-gate.sh` refuses it too ("changes an acceptance test it doesn't own"). Criterion 2's words could be read either way.
- Criterion 4 names two causes for allowing a call. The code also allows after `--amend`, on a branch that isn't `issue-<N>`, and with no `.factory/config`.
- `setup.sh` never overwrites a file, so a project that already has the old hook keeps it.

factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: code
factory-verdict: fail e7b8b9a9f42fd3d3ed6e0c9b935f72994e83e770 acceptance/322

<!-- next comment of the same run -->

## Verification of #322 at e7b8b9a: fail

`.factory/check.sh .` on the head: `CHECK PASSED`, exit 0. No amendments on origin; the lock is `acceptance/322`. The locked tests are unchanged since the lock. The PR changes no skill text.

### Criteria
1. **Write/Edit on a locked test is blocked, message names the file**: holds for absolute, relative, backslash, `..`, subfolder-cwd and symlinked-checkout paths (locked test and runs). Fails for two paths, findings 2 and 4.
2. **Write/Edit on a file no lock holds is allowed**: holds inside the checkout outside `test/acceptance`. Fails for a file outside the checkout, finding 3.
3. **Bash is allowed**: proven (`322-hook-allows-bash.test.sh`, check passed).
4. **Non-JSON input or no locks is allowed**: the no-locks half is proven. The non-JSON half fails, finding 1.
5. **Installed hook is the same as the template**: proven (`322-hook-same-after-setup.test.sh`; `cmp` on the head).

### Findings
All runs are of `skills/shape/templates/lock-acceptance.sh` on branch `issue-5-x` of a throwaway repo `$r` with tag `acceptance/5` and `ACCEPTANCE_DIR=test/acceptance`, with the JSON on stdin.

1. **Input that isn't JSON is blocked** (`lock-acceptance.sh`, `is_object`, which checks only the first `{`, bracket depth and strings).
   `{"tool_name":"Write","tool_input":{"file_path":"$r/test/acceptance/5.test.sh"},"cwd":"$r",}` printed `Blocked: test/acceptance/5.test.sh is a locked test...`, exit 2. `jq .` rejects this input. Also exit 2, with the same fields: bare words after the last value (`... oops}`), two strings with no colon or comma (`"a" "b"`), mismatched brackets (`"a":[}]`), an unquoted value (`"a":nope`), `{ this is not json ...}`, a leading double comma (`{,,`), and a bad escape (`"\q"`). The base also exits 2 for these, but criterion 4 fails on the head.
2. **A locked test reached through a symlink is allowed** (`rel()`, which resolves paths as text only). With `ln -s test/acceptance link`, a Write on `$r/link/5.test.sh` exits 0. A file symlink to the locked test also exits 0, for Write and for Edit. Same on the base.
3. **A file outside every checkout is blocked** (`rel()`, the `*/"$dir"/*` arm). A Write on `/tmp/<new dir>/scratch/test/acceptance/z.sh`, with cwd `$r`, printed `Blocked: test/acceptance/z.sh is a locked test`, exit 2. No lock holds that file. Same on the base.
4. **The message names the wrong file for a locked test with a `"` in its name** (`field()`, `[^"]*`). With `test/acceptance/a"b.test.sh` in the locked commit, an Edit on it exits 2 and prints `Blocked: test/acceptance/a is a locked test`. This is a minor edge.

5. **Weak locked test** (cause: test). `test/acceptance/322-hook-fails-open.test.sh` tries only non-JSON input that doesn't start with `{`, has unbalanced brackets or has raw control or non-UTF-8 bytes. So it passes while criterion 4 fails.

### Probes, so the next round need not repeat them
- Passed: paths relative, absolute, with backslashes, `..`, `./`, `//`, from a subfolder, through a symlinked checkout; pretty-printed JSON; NotebookEdit; two objects and truncated input (now exit 0, base exit 2); `src/test/acceptance/z.sh` (now exit 0, base exit 2); inputs of 100 kB, 1 MB and 5 MB (head 3.1 s at 5 MB, base 1.7 s, one run each).
- Conflicting criteria and criteria against specs: no contradiction found. Examples, property, budget, skipped refusals: none apply. Later issues: milestone 10 has no other open issue.

### Old faults
None.

### Notes for the owner
- `skills/shape/templates/settings.json` (the `matcher` line) and `.claude/settings.json` still run the hook for `Bash|PowerShell`. The PR's header, `lock-acceptance.sh` lines 2 to 3, now says the hook allows every shell command and doesn't read it, so those calls run the hook for nothing (`from-first-principles`).
- The hook also judges `MultiEdit` and `NotebookEdit`. The spec and ADR 0040 name only Write and Edit.
- A new file in `test/acceptance` is blocked. No lock holds it, but `merge-gate.sh` refuses it too ("changes an acceptance test it doesn't own"). Criterion 2's words could be read either way.
- Criterion 4 names two causes for allowing a call. The code also allows after `--amend`, on a branch that isn't `issue-<N>`, and with no `.factory/config`.
- `setup.sh` never overwrites a file, so a project that already has the old hook keeps it.

factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: code
factory-cause: test
factory-verdict: fail e7b8b9a9f42fd3d3ed6e0c9b935f72994e83e770 acceptance/322
