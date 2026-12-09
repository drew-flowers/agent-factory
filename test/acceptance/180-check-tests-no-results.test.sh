#!/usr/bin/env bash
# #180: .factory/check.sh runs each test without FACTORY_RESULTS, so a test that runs a check of its own can't
# write to the results file of the run that runs it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_checkout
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
exit 0
