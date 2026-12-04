#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #82: Given FACTORY_RESULTS naming a new file, and a checkout with a shell script that fails `bash -n`, when
# .factory/check.sh runs, then the file has the line "fail syntax".
# Given the same, with a shell script that shellcheck warns about, then the file has the line "fail shellcheck".
# Given a checkout where every step passes, then the file has no line that starts with "fail".
# The checkout is a throwaway one with this repo's ste-lint and one passing test.
source "$(dirname "$0")/../lib/factory.sh"
CHECK="$ROOT/.factory/check.sh"
# run_case <name> <script body or empty> <line that must be in the results, or empty for "no fail line">
run_case() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    co="$FX/checkout"
    mkdir -p "$co/skills/ste/tools" "$co/test/acceptance"
    cp "$ROOT/skills/ste/tools/"* "$co/skills/ste/tools/"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$co/test/acceptance/1.test.sh"
    [ -z "$2" ] || printf '%s\n' "$2" > "$co/bad.sh"
    results="$FX/results"
    STATUS=0; FACTORY_RESULTS="$results" bash "$CHECK" "$co" > "$OUT" 2>&1 || STATUS=$?
    [ -f "$results" ] || fail "the check wrote no results file"
    if [ -n "$3" ]; then
      expect_status 1
      grep -qxF "$3" "$results" || fail "the results file has no line \"$3\":
$(cat "$results")"
    else
      expect_status 0
      ! grep -q '^fail' "$results" || fail "the results file has a fail line when every step passed:
$(cat "$results")"
    fi
  ) || { echo "in the case: $1" >&2; exit 1; }
}
run_case "a script that fails bash -n" $'#!/usr/bin/env bash\nif then fi (' "fail syntax"
# SC2034, an unused variable, is a warning, and bash -n accepts the script.
run_case "a script shellcheck warns about" $'#!/usr/bin/env bash\nunused=1' "fail shellcheck"
run_case "every step passes" "" ""
exit 0
