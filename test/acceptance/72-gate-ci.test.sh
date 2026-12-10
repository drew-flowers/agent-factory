#!/usr/bin/env bash
# #72: Given check runs on the commits of an otherwise ready PR, when the gate runs, then it reads every check run
# on the head commit, and only those (ADR 0009).
# - Conclusions that are all success, neutral or skipped, or no check runs at all: the gate passes this rule, so it
#   merges the PR.
# - A failed run on a commit other than the head: the PR's earlier commit and the base branch's commit. The head's
#   runs passed. The gate merges the PR.
# - A run on the head with the conclusion failure, cancelled, timed_out or action_required: the gate refuses, and a
#   line of its output names the run and its conclusion. Each conclusion on its own, with a passing run beside it.
#   The run's name has a space in it.
# - A run on the head that is queued or in_progress: the gate refuses with a line that contains "CI still running"
#   and names the run. Each status on its own, with a passing run beside it. A run still going has no conclusion
#   yet.
# - More than 100 check runs on the head, with a failed one after the first 100: 150 runs, the first 120 pass, and
#   run 121 failed. The gate refuses, and a line names run 121.
# "Refuses": exit 1, "GATE: NOT READY", and the PR isn't merged.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/29-lib.sh"
fx_repo main on
fx_pr 5 9
keep pr

# merged: the gate, run for real, merges the PR.
merged() {
  fx_gate 9
  expect_status 0
  expect_line "GATE: MERGED into main"
  state_is '.pulls["9"].merged == true'
}

# refused: the gate, run for real, refuses the PR.
refused() {
  fx_gate 9
  expect_status 1
  expect_line "GATE: NOT READY"
  state_is '.pulls["9"].merged == false'
}

for runs in '[{"name": "a", "status": "completed", "conclusion": "success"},
              {"name": "b", "status": "completed", "conclusion": "neutral"},
              {"name": "c", "status": "completed", "conclusion": "skipped"}]' '[]' none; do
  ( use pr
    [ "$runs" = none ] || fx_check_runs "$HEAD_SHA" "$runs"
    merged
  ) || { echo "with the check runs: $runs" >&2; exit 1; }
done

( use pr
  earlier="$(git -C "$ORIGIN" rev-parse "$HEAD_SHA^")"
  basesha="$(git -C "$ORIGIN" rev-parse refs/heads/main)"
  for sha in "$earlier" "$basesha"; do
    fx_check_runs "$sha" '[{"name": "check", "status": "completed", "conclusion": "failure"}]'
  done
  fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"}]'
  merged
) || { echo "with a failed run on a commit other than the head" >&2; exit 1; }

for c in failure cancelled timed_out action_required; do
  ( use pr
    fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"},
      {"name": "check macos", "status": "completed", "conclusion": "'"$c"'"}]'
    refused
    grep -F "check macos" "$OUT" | grep -qF "$c" || fail "no line names the run 'check macos' and $c"
  ) || { echo "with the conclusion $c" >&2; exit 1; }
done

for st in queued in_progress; do
  ( use pr
    fx_check_runs "$HEAD_SHA" '[{"name": "check", "status": "completed", "conclusion": "success"},
      {"name": "check macos", "status": "'"$st"'", "conclusion": null}]'
    refused
    grep -F "CI still running" "$OUT" | grep -qF "check macos" || fail "no line says CI still running and names 'check macos'"
  ) || { echo "with the status $st" >&2; exit 1; }
done

( use pr
  fx_check_runs "$HEAD_SHA" "$(jq -n '[range(150) | {name: "run \(. + 1)", status: "completed",
    conclusion: (if . == 120 then "failure" else "success" end)}]')"
  refused
  grep -qw "run 121" "$OUT" || fail "no line names run 121"
) || { echo "with 150 check runs" >&2; exit 1; }
exit 0
