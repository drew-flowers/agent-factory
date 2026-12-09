#!/usr/bin/env bash
# #243: Given a trunk whose check fails unless FACTORY_CHECK_SHARD names a share other than 1, and an otherwise
# ready PR, when the gate runs with FACTORY_CHECK_SHARD=2/2 in its environment, then it refuses with
# "- check failed on a clean checkout". The same holds for other shares that aren't 1: 3/3, 2/5 and 02/2.
source "$(dirname "$0")/../lib/factory.sh"
run_case() { # <the caller's FACTORY_CHECK_SHARD>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    # As the check of PR #238 does: a step that fails, as shellcheck does on a bad script, runs in share 1 only.
    fx_check_script main "case \"\${FACTORY_CHECK_SHARD:-}\" in
  */*) k=\"\${FACTORY_CHECK_SHARD%%/*}\"; k=\"\${k#\"\${k%%[!0]*}\"}\"
    if [ \"\$k\" != 1 ]; then $FX_PASS_ALL; exit 0; fi ;;
esac
echo 'a step that runs only in share 1 failed' >&2
exit 1"
    fx_pr 3 7 main
    export FACTORY_CHECK_SHARD="$1"
    fx_gate 7 --dry-run
    expect_one_refusal "- check failed on a clean checkout"
  ) || { echo "with FACTORY_CHECK_SHARD='$1' in the gate's environment" >&2; exit 1; }
}
run_case 2/2
run_case 3/3
run_case 2/5
run_case 02/2
