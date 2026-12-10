#!/usr/bin/env bash
# #29, #121, #122: Given a PR whose only verdict is a pass for another commit, when the gate runs, then the verdict
# carries over only from a commit with the same patch, only if it names the newest lock, and only with git 2.39 or
# later (ADR 0020).
# - #29: a PR rebased with an unchanged patch, and a pass verdict for its old head: with --dry-run, the gate prints
#   "verdict carried from <old head>: same patch". The issue is risk:low and AUTO_MERGE is on, so it exits 0.
# - #29: an otherwise ready PR whose only pass verdict names another commit with a different patch: the gate exits 1
#   with "- no verdict for <head>: run verify-pr". The other commit is on another branch on origin, so the gate can
#   read its patch.
# - #122: the earlier head is the PR's head before a rebase onto a main that moved in another file. The issue has
#   one amendment, so the newest lock is acceptance/5.1. A verdict for the earlier head that names acceptance/5, or
#   no lock, doesn't carry over: the gate exits 1 and prints no "verdict carried" line. One that names
#   acceptance/5.1 carries over, and the gate would merge the PR.
# - #121: a git that fails for "git patch-id --verbatim", as a git older than 2.39 does, and a new head that is the
#   old head after a rebase: the gate exits 1 with "- no verdict for <new head>: run verify-pr". Its output says
#   that a verdict carries over only with git 2.39 or later.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/121-lib.sh"
source "$(dirname "$0")/122-lib.sh"
source "$(dirname "$0")/29-lib.sh"

fx_repo main on
FX_LOCK=branch fx_pr 5 9
keep pr

( use pr
  OLD_HEAD="$HEAD_SHA"
  echo "a newer change on main" > "$WORK/newer.txt"
  fx_commit_here "A newer change on main"
  g push -q origin HEAD:main
  g switch -q "$BRANCH"
  g rebase -q origin/main
  g push -q -f origin "$BRANCH"
  NEW_HEAD="$(git -C "$WORK" rev-parse HEAD)"
  [ "$NEW_HEAD" != "$OLD_HEAD" ] || fail "the rebase didn't move the PR"
  git -C "$ORIGIN" update-ref refs/pull/9/head "$NEW_HEAD" || fail "update-ref"
  g switch -q --detach origin/main
  fx_state --arg sha "$NEW_HEAD" '.pulls["9"].head.sha = $sha'
  fx_verdicts 9 "factory-verdict: pass $OLD_HEAD acceptance/5"
  fx_gate 9 --dry-run
  expect_line "verdict carried from $OLD_HEAD: same patch"
  expect_status 0
) || { echo "case: #29, a rebase with the same patch" >&2; exit 1; }

( use pr
  g switch -q -c other origin/main
  echo "a different change" > "$WORK/other.txt"
  fx_commit_here "A different change"
  g push -q origin other
  other="$(git -C "$WORK" rev-parse HEAD)"
  g switch -q --detach origin/main
  fx_verdicts 9 "factory-verdict: pass $other acceptance/5"
  fx_gate 9 --dry-run
  expect_one_refusal "- no verdict for $HEAD_SHA: run verify-pr"
  ! grep -F "verdict carried" "$OUT" >/dev/null || fail "the gate carried the verdict from a different patch"
) || { echo "case: #29, a verdict for another patch" >&2; exit 1; }

fresh
locked_pr 1
OLD_HEAD="$HEAD_SHA"
echo "a newer change on main" > "$WORK/newer.txt"
fx_commit main "A newer change on main"
g switch -q "$BRANCH"
g rebase -q origin/main
g push -q -f origin "$BRANCH"
NEW_HEAD="$(git -C "$WORK" rev-parse HEAD)"
[ "$NEW_HEAD" != "$OLD_HEAD" ] || fail "setup: the rebase didn't move the PR"
git -C "$ORIGIN" update-ref refs/pull/9/head "$NEW_HEAD" || fail "update-ref"
g switch -q --detach origin/main
fx_state --arg sha "$NEW_HEAD" '.pulls["9"].head.sha = $sha'
keep rebased OLD_HEAD NEW_HEAD

for verdict in "factory-verdict: pass $OLD_HEAD acceptance/5" "factory-verdict: pass $OLD_HEAD"; do
  ( use rebased
    fx_verdicts 9 "$verdict"
    fx_gate 9 --dry-run
    expect_status 1
    expect_line "GATE: NOT READY"
    ! grep -qF "verdict carried" "$OUT" || fail "with --dry-run, the gate carried over the verdict: $verdict"
    fx_gate 9
    expect_status 1
    expect_line "GATE: NOT READY"
    state_is '.pulls["9"].merged == false'
    ! grep -qF "verdict carried" "$OUT" || fail "the gate carried over the verdict: $verdict"
  ) || { echo "case: #122, the verdict $verdict" >&2; exit 1; }
done

( use rebased
  fx_verdicts 9 "factory-verdict: pass $OLD_HEAD acceptance/5.1"
  would_merge
  expect_line "verdict carried from $OLD_HEAD: same patch"
) || { echo "case: #122, a verdict that names the newest lock" >&2; exit 1; }

# The old git: the real one, but for patch-id --verbatim it prints its usage and exits 129, as git 2.38 does.
( fresh
  old_head
  moved_base
  new_head
  FX_REAL_GIT="$(command -v git)"; export FX_REAL_GIT
  mkdir "$FX/old-git"
  printf '%s\n' '#!/usr/bin/env bash' \
    'case " $* " in *" patch-id "*"--verbatim "*) echo "usage: git patch-id [--stable | --unstable]" >&2; exit 129 ;; esac' \
    'exec "$FX_REAL_GIT" "$@"' > "$FX/old-git/git"
  chmod +x "$FX/old-git/git"
  PATH="$FX/old-git:$PATH"
  ! git patch-id --verbatim < /dev/null > /dev/null 2>&1 || fail "setup: the old git has patch-id --verbatim"
  expect_no_verdict
  grep -qiE 'verdict carries over only with git 2\.39 or later' "$OUT" \
    || fail "the output doesn't say that a verdict carries over only with git 2.39 or later"
  fx_gate 9 --dry-run
  expect_one_refusal "- no verdict for $NEW_HEAD: run verify-pr"
) || { echo "case: #121, a git older than 2.39" >&2; exit 1; }
exit 0
