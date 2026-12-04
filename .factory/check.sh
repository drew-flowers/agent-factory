#!/usr/bin/env bash
# The project's one verification command. $1 is the checkout to verify. Exit 0 only if it's good.
# If FACTORY_RESULTS names a file, write one line per test file to it: "pass <path>" or "fail <path>", with the
# path relative to the checkout root. The gate reads it to see that every locked test ran and passed. A step that
# isn't a test writes "fail <step>" when it fails: syntax, shellcheck or ste-lint. lock-tests.sh reads those.
# Needs bash, git, python3 and shellcheck (pip install shellcheck-py).
set -u
results="${FACTORY_RESULTS:-}"
# A relative path is the caller's, not the checkout's.
case "$results" in "" | /*) ;; *) results="$PWD/$results" ;; esac
cd "${1:?usage: check.sh <checkout>}" || exit 1
failed=()
if [ -n "$results" ]; then : > "$results" || failed+=("can't write the results file: $results"); fi
# step_failed <step>: record a failed step that isn't a test, in the results too.
step_failed() {
  [ -z "$results" ] || printf 'fail %s\n' "$1" >> "$results"
}

# Every shell script in the checkout, tracked or not, so a builder's new files count before they're committed.
# A read loop, not mapfile, which macOS's bash 3.2 lacks.
scripts=()
while IFS= read -r f; do scripts+=("$f"); done < <(find . -path ./.git -prune -o -type f -name '*.sh' -print | sort)

echo "== syntax (${#scripts[@]} scripts)"
bad=0
for f in ${scripts[@]+"${scripts[@]}"}; do bash -n "$f" || { failed+=("syntax: $f"); bad=1; }; done
[ "$bad" = 0 ] || step_failed syntax

echo "== shellcheck"
if ! command -v shellcheck >/dev/null; then
  failed+=("shellcheck isn't installed: pip install shellcheck-py"); step_failed shellcheck
else
  # SC1090: the scripts source .factory/config on purpose.
  shellcheck -S warning -e SC1090 ${scripts[@]+"${scripts[@]}"} || { failed+=("shellcheck"); step_failed shellcheck; }
fi

echo "== ste-lint selftest"
python3 skills/ste/tools/ste-lint.py --selftest || { failed+=("ste-lint selftest"); step_failed ste-lint; }

# Tests are files named *.test.sh anywhere under test/. Each runs from the checkout root and passes by exiting 0.
tests=()
while IFS= read -r t; do tests+=("$t"); done < <(find test -type f -name '*.test.sh' 2>/dev/null | sort)
echo "== tests (${#tests[@]})"
# Each test runs without FACTORY_RESULTS, so a test that runs a check of its own can't write to this run's file.
for t in ${tests[@]+"${tests[@]}"}; do
  if (unset FACTORY_RESULTS; bash "$t"); then r=pass; echo "ok   $t"; else r=fail; echo "FAIL $t"; failed+=("test: $t"); fi
  [ -z "$results" ] || printf '%s %s\n' "$r" "$t" >> "$results"
done

if [ ${#failed[@]} -gt 0 ]; then
  echo "CHECK FAILED"; printf -- '- %s\n' "${failed[@]}"; exit 1
fi
echo "CHECK PASSED"
