#!/usr/bin/env bash
# #85: Given work-issue's step 6, then it says to run ci-wait.sh after pushing and before invoking verify-pr, and
# to fix a CI failure before asking for a verdict.
# Given work-issue's step 6, then it says to run ci-wait.sh before merge-gate.sh, and, when the gate says
# "CI still running", to run ci-wait.sh and then the gate again.
# Given work-issue's step 6, then it says that when GitHub cancelled a run that never started, the builder re-runs
# it once and waits again. It names the REST call that re-runs failed jobs.
# Step 6 is the numbered item "6." in the Workflow list. "Before": ci-wait.sh first appears earlier in the step
# than "verify-pr", and earlier than "merge-gate.sh". "Then the gate again": after "CI still running", the step
# names ci-wait.sh and then the gate, with "again".
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/work-issue/SKILL.md"
step="$(awk '/^## Workflow/{w=1; next} /^## /{w=0} w && /^6\. /{p=1; print; next} p && /^[0-9]+\. /{exit} p{print}' "$f")"
[ -n "$step" ] || fail "no step 6 in $f"
# before <a> <b>: <a> first appears in the step before <b> does, and both appear.
before() {
  case "$step" in *"$1"*) ;; *) fail "step 6 doesn't mention '$1'" ;; esac
  case "$step" in *"$2"*) ;; *) fail "step 6 doesn't mention '$2'" ;; esac
  local x="${step%%"$1"*}" y="${step%%"$2"*}"
  [ "${#x}" -lt "${#y}" ] || fail "step 6 mentions '$2' before '$1'"
}
before ci-wait.sh verify-pr
before ci-wait.sh merge-gate.sh
grep -qiE 'fix (the |a |any )?CI failure|CI fail[a-z]*[^.]*fix|fix[^.]*CI fail' <<<"$step" \
  || fail "step 6 doesn't say to fix a CI failure"
after="${step#*CI still running}"
[ "$after" != "$step" ] || fail "step 6 doesn't mention 'CI still running'"
grep -qE 'ci-wait\.sh[^.]*(gate|merge-gate\.sh)[^.]*again' <<<"$after" \
  || fail "after 'CI still running', step 6 doesn't say to run ci-wait.sh and then the gate again"
grep -qi 'cancel' <<<"$step" || fail "step 6 doesn't mention a cancelled run"
grep -qF 'rerun-failed-jobs' <<<"$step" || fail "step 6 doesn't name the rerun-failed-jobs call"
grep -qiw 'once' <<<"$step" || fail "step 6 doesn't say to re-run a cancelled run once"
exit 0
