# Retro notes: the factory building itself

Started 2026-12-02. The factory ran on its own repo: setup, `/shape` (both gates), then `/work-issue 14` up to the test lock. These are the problems that run found in the factory. Each one is input for the next `/shape`.

## Owner intent to carry into the next /shape

> I am often kicking off sessions from my phone, and would like this to be seamless.

Sessions started from the phone run in Claude Code cloud sessions. So every step of the factory must work in a cloud session.

## Findings

| # | Found at | Problem | Where it goes |
|---|---|---|---|
| 1 | Setup | The skills and the gate assume the trunk is `main`. This repo's default branch is `master`. | #15, #16 |
| 2 | Setup | `setup.sh` starts a new `CLAUDE.md` with a blank line. | SPEC Later list |
| 3 | Shape, step 3 | `/shape` keeps its draft uncommitted. A temporary container loses it, and a hook that requires a clean working tree refuses it. | SPEC Later list |
| 4 | Gate 1 | The factory has no idea of test helpers that several issues share. In `ACCEPTANCE_DIR`, the first issue owns them. In `test/lib/`, they're outside the lock. | SPEC Later list |
| 5 | Gate 1 | Nothing stops the gate judging a PR that changes the gate. `CLAUDE.md` says to run the trunk's copy, but nothing enforces it. | Not placed |
| 6 | Gate 2 cold read | When `.factory/config` is missing on the trunk, `source <(...)` succeeds on empty input. The gate then crashes on an unset variable (exit 127) and never prints its message. | #15, criterion on a missing config |
| 7 | Gate 2 | Cloud sessions refuse GitHub's GraphQL API. `merge-gate.sh` and most `gh` commands in the skills use it. | #14 |
| 8 | Work-issue 14, step 3 | Cloud sessions refuse tag pushes, and the GitHub API refuses ref writes. The test lock depends on `acceptance/<N>` tags on `origin`. | Not placed. Proposal: the lock uses a ref that cloud sessions can push, such as a branch. It must come before milestone 5. |
| 9 | Work-issue 14, step 2 | Today's gate retries `gh pr view` five times with a 3-second sleep. A test of a gate that can't reach GitHub takes 15 seconds. | Not placed |

## What worked

- The two cold reads. The first found 20 places where `SPEC.md` could read two ways. The second found a contradiction between two criteria, criteria that passed against any code, and the exit-127 bug.
- Tests written before the code. Two of them first passed against the old gate for the wrong reason, and the rule "a test that already passes proves nothing" caught that.

## State when this session stopped

- `master`: factory setup, `CLAUDE.md`, the approved `SPEC.md`.
- Issues #14, #15 and #16 exist, in that order. #14 is `factory:in-progress`.
- Branch `issue-14-rest-api`: test helpers in `test/lib/`, and the locked tests at commit `864002c`. The `acceptance/14` tag still needs a push from a machine that allows it.
