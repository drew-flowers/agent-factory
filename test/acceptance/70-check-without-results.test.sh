#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #70: Given FACTORY_RESULTS unset, when .factory/check.sh runs, then it creates no results file in the checkout,
# and its exit status is the same as before this change.
# "No results file": no file appears in the checkout. "The same exit status": 0 when every test passes, 1 when one
# fails, as before.
source "$(dirname "$0")/../lib/factory.sh"
CHECK="$ROOT/.factory/check.sh"
for code in 0 1; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    unset FACTORY_RESULTS
    co="$FX/checkout"
    mkdir -p "$co/skills/ste/tools" "$co/test/acceptance"
    cp "$ROOT/skills/ste/tools/"* "$co/skills/ste/tools/"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$co/test/acceptance/1.test.sh"
    printf '#!/usr/bin/env bash\nexit %s\n' "$code" > "$co/test/acceptance/2.test.sh"
    before="$(cd "$co" && find . -type f | sort)"
    STATUS=0; bash "$CHECK" "$co" > "$OUT" 2>&1 || STATUS=$?
    expect_status "$code"
    after="$(cd "$co" && find . -type f -not -name '*.pyc' | sort)"
    [ "$after" = "$before" ] || fail "the check left files in the checkout:
$(diff <(echo "$before") <(echo "$after"))"
  ) || { echo "with test 2 exiting $code" >&2; exit 1; }
done
exit 0
