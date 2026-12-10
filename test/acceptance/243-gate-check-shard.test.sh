#!/usr/bin/env bash
# #243: Given a trunk whose check fails unless FACTORY_CHECK_SHARD names a share other than 1, and an otherwise
# ready PR, when the gate runs with FACTORY_CHECK_SHARD=2/2 in its environment, then it refuses with
# "- check failed on a clean checkout". The same holds for other shares that aren't 1: 3/3, 2/5 and 02/2.
# Given a trunk whose check writes the value of FACTORY_CHECK_SHARD that it sees to a file, when the gate runs with
# FACTORY_CHECK_SHARD=2/2 in its environment, then the check sees the variable unset. The same holds when the
# caller sets it to 1/1, 1/2, an empty value, or one that isn't a share.
source "$(dirname "$0")/../lib/factory.sh"
export GC_N=3 GC_PR=7
source "$(dirname "$0")/30-lib.sh"
seen="$FX/seen"

gc_repo on
# As the check of PR #238 does: a step that fails, as shellcheck does on a bad script, runs in share 1 only.
gc_at start
gc_file .factory/check.sh "#!/usr/bin/env bash
case \"\${FACTORY_CHECK_SHARD:-}\" in
  */*) k=\"\${FACTORY_CHECK_SHARD%%/*}\"; k=\"\${k#\"\${k%%[!0]*}\"}\"
    if [ \"\$k\" != 1 ]; then $FX_PASS_ALL; exit 0; fi ;;
esac
echo 'a step that runs only in share 1 failed' >&2
exit 1"
gc_name refuse; gc_lock refuse
# The check records "set:<value>" or "unset". A missing record means the check didn't run.
gc_at start
gc_file .factory/check.sh "#!/usr/bin/env bash
if [ -n \"\${FACTORY_CHECK_SHARD+set}\" ]; then printf 'set:%s\n' \"\$FACTORY_CHECK_SHARD\"
else echo unset; fi > $(printf %q "$seen")
$FX_PASS_ALL
exit 0"
gc_name record; gc_lock record
gc_save

for share in 2/2 3/3 2/5 02/2; do
  ( gc_pr refuse refuse-lock refuse-impl
    export FACTORY_CHECK_SHARD="$share"
    fx_gate 7 --dry-run
    expect_one_refusal "- check failed on a clean checkout"
  ) || { echo "with FACTORY_CHECK_SHARD='$share' in the gate's environment, and a check that fails in share 1" >&2; exit 1; }
done
for share in 2/2 1/1 1/2 "" "two of two"; do
  ( gc_pr record record-lock record-impl
    export FACTORY_CHECK_SHARD="$share"
    fx_gate 7 --dry-run
    [ -f "$seen" ] || fail "the check didn't run"
    [ "$(cat "$seen")" = unset ] || fail "the check saw FACTORY_CHECK_SHARD $(cat "$seen"), not unset"
  ) || { echo "with FACTORY_CHECK_SHARD='$share' in the gate's environment, and a check that records it" >&2; exit 1; }
done
exit 0
