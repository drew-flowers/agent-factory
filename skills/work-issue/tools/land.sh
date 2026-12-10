#!/usr/bin/env bash
# land.sh <pr>: take a PR from CI to the merge. It waits for CI with ci-wait.sh, runs the trunk's copy of the gate,
# and while the gate says "CI still running" it waits with ci-wait.sh and runs the gate again. Then it says what to
# do next, in a last line "LAND: <result>". Run it in the repo's clone, after the verifier's verdict. Its settings
# are ci-wait.sh's. It never pushes, rebases or verifies: the result says which of those the builder does.
# Exit status, with the result and what the builder does:
#   0  MERGED            the gate merged the PR, or had merged it already
#   1  REFUSED           ci-wait.sh stopped for another reason, such as a bad setting, or the gate refused for a
#                        reason that the results below don't cover: read the lines above, and fix that
#   2  CI FAILED         a run failed, and the lines above give each one's link: fix it, or re-run it if GitHub
#                        cancelled it before a runner took it. Or CI didn't start on the head, though it ran on an
#                        earlier head: push again. The gate didn't run.
#   3  CI STILL RUNNING  ci-wait.sh stopped waiting: run land.sh again
#   4  NEEDS OWNER       the gate sends the PR to the owner: report it
#   5  BEHIND            the branch is behind its base: rebase it, push it, and run land.sh again
#   6  NEEDS VERDICT     the PR has no verdict that counts: run the verifier, then land.sh again
set -u
tools="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
own="skills/work-issue/tools"
# result <code> <name>: print the last line and stop.
result() { echo "LAND: $2"; exit "$1"; }
refuse() { echo "land.sh: $*" >&2; result 1 REFUSED; }

[ $# -eq 1 ] && [[ "$1" =~ ^[1-9][0-9]{0,8}$ ]] || refuse "usage: land.sh <pr>, where <pr> is a number such as 12"
PR="$1"
top="$(git rev-parse --show-toplevel 2>/dev/null)" && cd "$top" || refuse "run it in the repo's clone"

tmp="$(mktemp -d)" || refuse "can't make a folder for the gate"
trap 'rm -rf "$tmp"' EXIT
log="$tmp/log"

# The trunk's copy of the gate: it refuses to run from a copy that isn't the trunk's, so run the trunk's own bytes.
# A repo whose trunk holds no gate, such as a project that uses the plugin's, runs the gate beside this script.
gate="$tools/merge-gate.sh"
trunk="$(bash "$tools/trunk.sh")" || refuse "can't find the trunk"
git fetch -q --no-tags origin "+refs/heads/$trunk:refs/remotes/origin/$trunk" || refuse "can't fetch $trunk"
if git cat-file -e "origin/$trunk:$own/merge-gate.sh" 2>/dev/null; then
  git show "origin/$trunk:$own/merge-gate.sh" > "$tmp/merge-gate.sh" || refuse "can't read the trunk's gate"
  git show "origin/$trunk:$own/trunk.sh" > "$tmp/trunk.sh" 2>/dev/null || cp "$tools/trunk.sh" "$tmp/trunk.sh"
  gate="$tmp/merge-gate.sh"
fi

# run <command>...: run it with its output on the screen and in $log. Sets $rc to its exit status.
run() { "$@" 2>&1 | tee "$log"; rc="${PIPESTATUS[0]}"; }

# wait_for_ci: run ci-wait.sh, or stop with the result for how it ended.
wait_for_ci() {
  run bash "$tools/ci-wait.sh" "$PR"
  case "$rc" in
    0) ;;
    1) if grep -qE "^CI (failed|didn't start): " "$log"; then result 2 "CI FAILED"; else result 1 REFUSED; fi ;;
    2) result 3 "CI STILL RUNNING" ;;
    *) result 1 REFUSED ;;
  esac
}

wait_for_ci
while :; do
  run bash "$gate" "$PR"
  case "$rc" in
    0) result 0 MERGED ;;
    2) result 4 "NEEDS OWNER" ;;
    1) ;;
    *) result 1 REFUSED ;;
  esac
  # The reasons are the lines after "GATE: NOT READY". Any other shape of refusal is one that land.sh doesn't know.
  reasons="$(awk '/^GATE: NOT READY$/ { on = 1; next } on && NF' "$log" | tr -d '\r')"
  [ -n "$reasons" ] || result 1 REFUSED
  if grep -q '^- CI still running: ' <<<"$reasons"; then wait_for_ci; continue; fi
  behind='^- branch is behind .*: rebase it$'
  verdict='^- (no verdict for |the verdict ).*: run verify-pr$'
  ! grep -qvE -e "$behind" -e "$verdict" <<<"$reasons" || result 1 REFUSED
  ! grep -qE "$behind" <<<"$reasons" || result 5 BEHIND
  result 6 "NEEDS VERDICT"
done
