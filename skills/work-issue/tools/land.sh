#!/usr/bin/env bash
# land.sh <pr>: take a PR from CI to the merge. It waits for CI with ci-wait.sh, runs the trunk's copy of the gate,
# and while the gate says "CI still running" it waits with ci-wait.sh and runs the gate again. Then it says what to
# do next, in a last line "LAND: <result>". Run it in the repo's clone, after the verifier's verdict. Its settings
# are ci-wait.sh's. It never pushes, rebases or verifies: the result says which of those the builder does.
# The gate refuses to run from a copy that isn't the trunk's, so it runs the trunk's own bytes: every file of the
# trunk's skills/work-issue/tools, because the gate can source any of them. A repo whose trunk holds no gate, such as
# a project that uses the plugin's, runs the gate beside this script. The gate's reasons are the lines after
# "GATE: NOT READY", and a refusal of any other shape is one that it doesn't know.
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

. "$tools/whole-number.sh" || refuse "can't read $own/whole-number.sh beside land.sh"
. "$tools/gate-files.sh" || refuse "can't read $own/gate-files.sh beside land.sh"
[ $# -eq 1 ] && whole_number "$1" above-0 no-leading-zeros max=999999999 >/dev/null || refuse "usage: land.sh <pr>, where <pr> is a number such as 12"
PR="$1"
top="$(git rev-parse --show-toplevel 2>/dev/null)" && cd "$top" || refuse "run it in the repo's clone"

tmp="$(mktemp -d)" || refuse "can't make a folder for the gate"
trap 'rm -rf "$tmp"' EXIT
log="$tmp/log"

gate="$tools/merge-gate.sh"
trunk="$(bash "$tools/trunk.sh")" || refuse "can't find the trunk"
git fetch -q --no-tags origin "+refs/heads/$trunk:refs/remotes/origin/$trunk" || refuse "can't fetch $trunk"
if git cat-file -e "origin/$trunk:$own/merge-gate.sh" 2>/dev/null; then
  while IFS= read -r -d '' f; do
    to="$tmp/tools/${f#"$own/"}"
    mkdir -p "${to%/*}" && git show "origin/$trunk:$f" > "$to" || refuse "can't read the trunk's gate"
  done < <(gate_files "$trunk")
  gate="$tmp/tools/merge-gate.sh"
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
  reasons="$(awk '/^GATE: NOT READY$/ { on = 1; next } on && NF' "$log" | tr -d '\r')"
  [ -n "$reasons" ] || result 1 REFUSED
  if grep -q '^- CI still running: ' <<<"$reasons"; then wait_for_ci; continue; fi
  behind='^- branch is behind .*: rebase it$'
  verdict='^- (no verdict for |the verdict ).*: run verify-pr$'
  ! grep -qvE -e "$behind" -e "$verdict" <<<"$reasons" || result 1 REFUSED
  ! grep -qE "$behind" <<<"$reasons" || result 5 BEHIND
  result 6 "NEEDS VERDICT"
done
