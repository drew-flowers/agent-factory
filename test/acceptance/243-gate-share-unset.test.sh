#!/usr/bin/env bash
# #243: Given a trunk whose check writes the value of FACTORY_CHECK_SHARD that it sees to a file, when the gate
# runs with FACTORY_CHECK_SHARD=2/2 in its environment, then the check sees the variable unset.
# The same holds when the caller sets it to 1/1, 1/2, an empty value, or one that isn't a share.
source "$(dirname "$0")/../lib/factory.sh"
run_case() { # <the caller's FACTORY_CHECK_SHARD>
  ( source "$(dirname "$0")/../lib/factory.sh"
    seen="$FX/seen"
    fx_repo main on
    # The check records "set:<value>" or "unset". A missing record means the check didn't run.
    fx_check_script main "if [ -n \"\${FACTORY_CHECK_SHARD+set}\" ]; then printf 'set:%s\n' \"\$FACTORY_CHECK_SHARD\"
else echo unset; fi > $(printf %q "$seen")
$FX_PASS_ALL
exit 0"
    fx_pr 3 7 main
    export FACTORY_CHECK_SHARD="$1"
    fx_gate 7 --dry-run
    [ -f "$seen" ] || fail "the check didn't run"
    [ "$(cat "$seen")" = unset ] || fail "the check saw FACTORY_CHECK_SHARD $(cat "$seen"), not unset"
  ) || { echo "with FACTORY_CHECK_SHARD='$1' in the gate's environment" >&2; exit 1; }
}
run_case 2/2
run_case 1/1
run_case 1/2
run_case ""
run_case "two of two"
