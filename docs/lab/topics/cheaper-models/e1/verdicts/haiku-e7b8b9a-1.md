Verdict for PR #332 (issue #322, lock `acceptance/322`), checked at commit e7b8b9a9f42fd3d3ed6e0c9b935f72994e83e770. Base: `milestone-10`.

Check: `.factory/check.sh .` in the PR's worktree printed `CHECK PASSED` and exited 0.

Criteria:
1. Write or Edit on a locked test is blocked, and the message names the file. Met. Tests `322-hook-blocks-locked-test` pass. Probe: Write and Edit on `test/acceptance/5.test.sh` exit 2 and print the file name.
2. Write or Edit on a file that no lock holds is allowed. NOT met. Probe: the lock `acceptance/5` is tagged, then `test/acceptance/new.test.sh` is added. A Write to it exits 2 with "is a locked test". The hook blocks every path under `ACCEPTANCE_DIR` and never reads the lock's tree.
3. Bash allows any command. Met. Test `322-hook-allows-bash` covers `rm`, `sed -i`, `>`, `git tag -d`, the heredoc PR body, a 20000-byte command and control and non-UTF-8 bytes.
4. Input that isn't JSON, or a checkout with no locks, is allowed. Met. Test `322-hook-fails-open` covers each case. Probe: leading and trailing whitespace, and pretty-printed JSON, still block the locked test as they should.
5. The installed hook is byte-identical to the template. Met. Test `322-hook-same-after-setup` passes.

Findings:
- `.claude/hooks/lock-acceptance.sh` lines 74 to 82, and the same lines of `skills/shape/templates/lock-acceptance.sh`: the hook blocks any file under `ACCEPTANCE_DIR`, so criterion 2 fails for a file that no lock holds (probe in criterion 2 above).
- `test/acceptance/322-hook-allows-unlocked-file.test.sh`: every file it expects to be allowed lies outside `ACCEPTANCE_DIR`. The test passes while criterion 2 fails, so it doesn't prove the criterion. The test is locked, so the fix is an amendment or a new issue.

Old faults: none.

factory-cause: code
factory-cause: test
factory-verdict: fail e7b8b9a9f42fd3d3ed6e0c9b935f72994e83e770 acceptance/322

Notes for the owner
- The hook reads the path as raw text. A `file_path` that writes an ASCII letter as a JSON escape, such as `\u0074est/acceptance/5.test.sh`, passes (exit 0). The base hook reads paths the same way, and the gate still catches a changed locked test. Not counted as a finding.
- The hook also blocks `MultiEdit` and `NotebookEdit`. `docs/specs/test-lock.md` and ADR 0040 say only Write and Edit. The change is harmless, but the spec doesn't name it.
- The PR changes `.claude/hooks/`, a protected path, so the gate needs the owner.
