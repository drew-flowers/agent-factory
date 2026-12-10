#!/usr/bin/env bash
# The tests that a share of the check runs don't see FACTORY_CHECK_SHARD, so a test that runs the check itself, as
# the #163 tests do, gets the whole check. Extends #235's tests of FACTORY_CHECK_SHARD.
# Nor do they see FACTORY_CHECK_TESTS (#326), whatever value made the check run them.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/235-lib.sh"
rm -f "$CO/bin/broken.sh"
printf '#!/usr/bin/env bash\necho "${FACTORY_CHECK_SHARD-unset} ${FACTORY_CHECK_TESTS-unset}" > %q\n' "$FX/seen" \
  > "$CO/test/t01.test.sh"
for share in 1/1 1/2 1/3; do
  rm -f "$FX/seen"
  FACTORY_CHECK_TESTS=on run_share "$share"
  expect_status 0
  [ "$(cat "$FX/seen" 2>/dev/null)" = "unset unset" ] \
    || fail "with FACTORY_CHECK_SHARD=$share and FACTORY_CHECK_TESTS=on, the test saw: $(cat "$FX/seen" 2>/dev/null)"
done
exit 0
