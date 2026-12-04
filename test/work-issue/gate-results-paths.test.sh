#!/usr/bin/env bash
# The verifier's findings on PR 77:
# - A locked test whose path has characters outside ASCII passes when the check reports it as passed. git quotes
#   such paths by default, and no check writes the quoted form.
# - An ACCEPTANCE_TESTS exported by whoever runs the gate doesn't count: only the trunk's config sets it. Here it
#   would exclude every locked file, and the check reports none, so the gate must refuse.
source "$(dirname "$0")/../lib/factory.sh"
( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_issue_branch 5
  dir="$WORK/test/acceptance"
  mkdir -p "$dir"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$dir/5-café.test.sh"
  fx_commit_here "Add acceptance tests for #5"
  g tag acceptance/5; g push -q origin refs/tags/acceptance/5
  echo "change for #5" > "$WORK/change-5.txt"
  fx_commit_here "Implement #5"
  fx_pr_open 5 9 main
  fx_gate 9
  expect_status 0
  state_is '.pulls["9"].merged == true'
) || { echo "with a locked test named 5-café.test.sh" >&2; exit 1; }

( source "$(dirname "$0")/../lib/factory.sh"
  fx_repo main on
  fx_check_script main "printf 'pass other\n' > \"\$FACTORY_RESULTS\"; exit 0"
  fx_pr 5 9
  ACCEPTANCE_TESTS='^$' fx_gate 9
  expect_status 1
  grep -qF "locked test didn't run: test/" "$OUT" || fail "the gate didn't say the locked test didn't run"
) || { echo "with ACCEPTANCE_TESTS exported by the caller" >&2; exit 1; }
exit 0
