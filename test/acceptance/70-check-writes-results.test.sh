#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #70: Given FACTORY_RESULTS naming a new file, when .factory/check.sh runs on a checkout, then that file has a line
# for each *.test.sh file under test/. The line is "pass <path>" if the test exited 0, and "fail <path>" if not.
# <path> is relative to the checkout root, such as test/acceptance/5.test.sh.
# Given a checkout where one test fails, then the file has "fail <path>" for that test, "pass <path>" for the
# others, and the check exits 1.
# The checkout is a throwaway one: this repo's ste-lint, and tests in several folders, one with a space in its name,
# and a file under test/ that isn't a *.test.sh. "A line for each": exactly those lines, in any order.
source "$(dirname "$0")/../lib/factory.sh"
CHECK="$ROOT/.factory/check.sh"
# make_checkout <dir> <exit of test/acceptance/2.test.sh>
make_checkout() {
  mkdir -p "$1/skills/ste/tools" "$1/test/acceptance" "$1/test/a b" "$1/test/lib"
  cp "$ROOT/skills/ste/tools/"* "$1/skills/ste/tools/"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$1/test/acceptance/1.test.sh"
  printf '#!/usr/bin/env bash\nexit %s\n' "$2" > "$1/test/acceptance/2.test.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$1/test/a b/3.test.sh"
  printf '#!/usr/bin/env bash\n# a helper, not a test\n' > "$1/test/lib/helper.sh"
}
for second in 0 1; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    co="$FX/checkout"; make_checkout "$co" "$second"
    results="$FX/results"
    STATUS=0; FACTORY_RESULTS="$results" bash "$CHECK" "$co" > "$OUT" 2>&1 || STATUS=$?
    [ -f "$results" ] || fail "the check wrote no results file"
    if [ "$second" = 0 ]; then mark=pass; expect_status 0; else mark=fail; expect_status 1; fi
    want="$(printf '%s\n' "pass test/acceptance/1.test.sh" "$mark test/acceptance/2.test.sh" "pass test/a b/3.test.sh" | sort)"
    got="$(sort "$results")"
    [ "$got" = "$want" ] || fail "the results file isn't what the tests did:
$(diff <(echo "$want") <(echo "$got"))"
  ) || { echo "with test 2 exiting $second" >&2; exit 1; }
done
exit 0
