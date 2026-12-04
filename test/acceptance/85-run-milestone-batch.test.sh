#!/usr/bin/env bash
# #85: Given run-milestone's "Building a batch", then it says to run ci-wait.sh before verify-pr and before
# merge-gate.sh, and to wait and run the gate again on "CI still running".
# The section runs from "## Building a batch" to the next "## " heading. "Before": ci-wait.sh first appears earlier
# in the section than "verify-pr" and "merge-gate.sh" do. "Wait and run the gate again": after "CI still running",
# the section names ci-wait.sh and then the gate, with "again".
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/run-milestone/SKILL.md"
sec="$(awk '/^## Building a batch/{p=1; next} /^## /{p=0} p' "$f")"
[ -n "$sec" ] || fail "no 'Building a batch' section in $f"
for a in ci-wait.sh verify-pr merge-gate.sh "CI still running"; do
  case "$sec" in *"$a"*) ;; *) fail "the section doesn't mention '$a'" ;; esac
done
x="${sec%%ci-wait.sh*}"
for b in verify-pr merge-gate.sh; do
  y="${sec%%"$b"*}"
  [ "${#x}" -lt "${#y}" ] || fail "the section mentions '$b' before ci-wait.sh"
done
after="${sec#*CI still running}"
grep -qE 'ci-wait\.sh[^.]*(gate|merge-gate\.sh)[^.]*again' <<<"$after" \
  || fail "after 'CI still running', the section doesn't say to run ci-wait.sh and then the gate again"
exit 0
