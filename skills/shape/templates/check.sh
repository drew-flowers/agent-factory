#!/usr/bin/env bash
# The project's one verification command. $1 is the checkout to verify. Exit 0 only if it's good.
#
# The gate runs it with FACTORY_RESULTS set to a file path. Write one line per test file there, so the gate can
# see that every locked acceptance test ran and passed:
#   pass <path>    every test in the file ran and passed
#   fail <path>    anything else
# <path> is relative to the checkout root, such as test/acceptance/5.test.sh. For example, in a loop over tests:
#   if run_test "$t"; then r=pass; else r=fail; fi
#   [ -z "${FACTORY_RESULTS:-}" ] || printf '%s %s\n' "$r" "$t" >> "$FACTORY_RESULTS"
# A step that isn't a test, such as a linter, writes "fail <step>" when it fails, such as "fail lint". Before it
# locks new acceptance tests, lock-tests.sh refuses while the results hold a fail line for anything else.
# The gate ignores these lines.
#
# FACTORY_ONLY_TESTS names the only tests to run: paths relative to the checkout root, one a line, each as <path>
# above. Run those tests and no other. Still run every step that isn't a test. Unset or empty means every test.
# For a line that isn't empty and names no test, write "fail <line>" and exit 1. Such a run proves no merge: the
# gate unsets the setting before its own run. If the project's test tool can't run single tests, run every test,
# and write a comment here that names FACTORY_ONLY_TESTS and says so.
#
# The rules in .factory/rules/ run first. Each is an executable that the check calls as <rule> <checkout>. It
# prints one line for each finding and exits 1 if it found anything. The check puts the rule's name before each
# line, and writes "fail rule:<name>" for a rule that doesn't exit 0.
set -u
results="${FACTORY_RESULTS:-}"
case "$results" in "" | /*) ;; *) results="$PWD/$results" ;; esac
cd "${1:?usage: check.sh <checkout>}" || exit 1
co="$(pwd)"
[ -z "$results" ] || : > "$results" || exit 1
ok=1

rout="$(mktemp)" || exit 1
while IFS= read -r r; do
  { [ -f "$r" ] && [ -x "$r" ]; } || continue
  name="${r##*/}"
  rc=0; "$co/$r" "$co" < /dev/null > "$rout" 2>&1 || rc=$?
  while IFS= read -r line || [ -n "$line" ]; do printf '%s: %s\n' "$name" "$line"; done < "$rout"
  [ "$rc" = 0 ] && continue
  [ "$rc" = 1 ] || echo "$name: the rule broke: it exited $rc, not 0 or 1"
  ok=0; [ -z "$results" ] || printf 'fail rule:%s\n' "$name" >> "$results"
done < <(find .factory/rules -mindepth 1 -maxdepth 1 2>/dev/null | LC_ALL=C sort)
rm -f "$rout"

echo "No check configured: edit .factory/check.sh" >&2
[ "$ok" = 1 ] || echo "A rule failed." >&2
exit 1
