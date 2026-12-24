#!/usr/bin/env bash
# #662: For every value of FACTORY_ONLY_TESTS, FACTORY_CHECK_TESTS and FACTORY_CHECK_SHARD in the caller's shell,
# base-check.sh runs the issue's tests and no other. Edges: off, 2/2, test/old.test.sh. States: one test file, or two.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
source "$(dirname "$0")/662-lib.sh"

for files in "5" "5 5-more"; do
  ( rm -rf "$ORIGIN" "$WORK"
    read -r -a names <<<"$files"
    usual_pr "${names[@]}"
    want=()
    for n in "${names[@]}"; do want+=("test/acceptance/$n.test.sh"); done
    for setting in FACTORY_CHECK_TESTS=off FACTORY_CHECK_SHARD=2/2 FACTORY_ONLY_TESTS=test/old.test.sh; do
      clear_records
      export "${setting?}"
      base_check main 5
      unset "${setting%%=*}"
      expect_status 1
      expect_ran "${want[@]}"
    done
  ) || { echo "with the test files: $files" >&2; exit 1; }
done
exit 0
