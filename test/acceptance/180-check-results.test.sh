#!/usr/bin/env bash
# #180: .factory/check.sh and its results file, FACTORY_RESULTS:
# - A relative FACTORY_RESULTS path is the caller's: the check, run from one folder on a checkout in another, writes
#   the results under the caller's folder, and nothing in the checkout.
# - The check runs each test without FACTORY_RESULTS, so a test that runs a check of its own can't write to the
#   results file of the run that runs it.
# The checkout's ste-lint is a stub whose selftest passes at once: these cases test the results and the tests.
# Each case starts from the saved checkout, with the passing test test/a.test.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_checkout
printf '%s\n' 'import sys' 'sys.exit(0)' > "$CO/skills/ste/tools/ste-lint.py"
fx_save checkout

( fx_restore checkout
  mkdir -p "$FX/caller/out"
  (cd "$FX/caller" && FACTORY_RESULTS=out/results bash "$CHECK" "$CO") > "$OUT" 2>&1 || fail "the check failed"
  [ -f "$FX/caller/out/results" ] || fail "no results under the caller's folder"
  grep -qxF "pass test/a.test.sh" "$FX/caller/out/results" || fail "the results have no pass line for the test:
$(cat "$FX/caller/out/results")"
  [ ! -e "$CO/out" ] || fail "the check wrote the results in the checkout"
) || { echo "case: a relative FACTORY_RESULTS" >&2; exit 1; }

( fx_restore checkout
  cat > "$CO/test/b.test.sh" <<EOF
#!/usr/bin/env bash
if [ -n "\${FACTORY_RESULTS:-}" ]; then
  echo "pass test/not-a-test.test.sh" >> "\$FACTORY_RESULTS"
  touch "$FX/saw-results"
fi
exit 0
EOF
  run_check180
  expect_status 0
  [ ! -e "$FX/saw-results" ] || fail "a test ran with FACTORY_RESULTS set"
  want="$(printf '%s\n' "pass test/a.test.sh" "pass test/b.test.sh")"
  [ "$(cat "$RESULTS")" = "$want" ] || fail "the results aren't the two tests':
$(cat "$RESULTS")"
) || { echo "case: the tests run without FACTORY_RESULTS" >&2; exit 1; }
exit 0
