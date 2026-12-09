#!/usr/bin/env bash
# #164: Given merge-gate.sh, then it doesn't read FACTORY_PARALLEL.
# "Doesn't read": the script's text doesn't name FACTORY_PARALLEL, build a FACTORY_ name at run time (FACTORY_$x,
# FACTORY_"$x", ${!x}), or list the environment (printenv, or env with no command). And a dry run of the gate on a
# ready PR gives the same exit status and output with FACTORY_PARALLEL unset as with it set to 1, 5, 0, -3, 2.5,
# " 3", "03", "abc", empty, or a value with a control character.
source "$(dirname "$0")/../lib/factory.sh"
[ -f "$GATE" ] || fail "no $GATE"
hits="$(grep -n 'FACTORY_PARALLEL' "$GATE" || true)"
[ -z "$hits" ] || fail "merge-gate.sh names FACTORY_PARALLEL:
$hits"
hits="$(grep -nE 'FACTORY_\$|FACTORY_"\$|\$\{!' "$GATE" || true)"
[ -z "$hits" ] || fail "merge-gate.sh builds a FACTORY_ name at run time:
$hits"
hits="$(grep -nE '(^|[^[:alnum:]_])(printenv|env)[[:space:]]*($|[|;)>&])' "$GATE" || true)"
[ -z "$hits" ] || fail "merge-gate.sh lists the environment:
$hits"
fx_repo main off
fx_pr 5 9
unset FACTORY_PARALLEL
fx_gate 9 --dry-run
base_status="$STATUS"
cp "$OUT" "$FX/base-out"
for v in 1 5 0 -3 2.5 " 3" 03 abc "" $'4\x01'; do
  export FACTORY_PARALLEL="$v"
  fx_gate 9 --dry-run
  [ "$STATUS" = "$base_status" ] || fail "with FACTORY_PARALLEL='$v' the gate exits $STATUS, not $base_status"
  cmp -s "$OUT" "$FX/base-out" || fail "with FACTORY_PARALLEL='$v' the gate's output differs from the run without it"
done
exit 0
