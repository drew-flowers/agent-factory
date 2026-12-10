#!/usr/bin/env bash
# #84, #98, #116: Given the runs on the PR's head at the first poll, when ci-wait.sh runs, then it ends at that poll:
# - #84: runs that all ended success, neutral or skipped, or no runs: it exits 0 without waiting. "Without waiting":
#   with FACTORY_CI_POLL at 30, it ends in less than 15 seconds, and it doesn't call sleep.
# - #84: a run that ended any other way, such as failure or cancelled: it exits 1, and prints a line for each such
#   run, with its name and conclusion. Each of failure, cancelled, timed_out and action_required, on a run whose
#   name has a space, with a passing run beside it. Then two failed runs at once: both are named.
# - #84: more than 100 check runs on the head, with a failed one after the first 100: it exits 1. 150 runs: the
#   first 120 pass, and run 121 failed. The line names it.
# - #84: a failed run on a commit other than the head: it exits 0. The failed run is on the PR's earlier commit and
#   on the base branch's commit. The head's runs passed.
# - #98: a run that ended any way but success, neutral or skipped, and has a details_url: the line for it contains
#   the URL. "Any way but": each of failure, cancelled, timed_out, action_required, stale and startup_failure, on a
#   run whose name has a space, beside a passing run. "The line for it": the output line that names the run. Then
#   two failed runs at once, each with its own URL: each run's line has its own URL.
# - #98: such a run with no details_url: its line still names the run and its conclusion. "No details_url": the
#   field is missing, null, or "". The run is "check macos", ended cancelled. Its line names both, and says nothing
#   of "null".
# - #116: a repo with no active workflow and a head with no runs: it exits 0 at its first poll. "No active
#   workflow": no workflows at all, or only disabled ones, in each of GitHub's disabled states. FACTORY_CI_POLL is
#   30. "At its first poll": it polled once, and ended in less than 15 seconds.
# Where the old tests gave FACTORY_CI_WAIT=5 and FACTORY_CI_POLL=1, so do these cases.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/84-lib.sh"
ci_fixture

for runs in '[{"name": "a", "status": "completed", "conclusion": "success"},
              {"name": "b", "status": "completed", "conclusion": "neutral"},
              {"name": "c", "status": "completed", "conclusion": "skipped"}]' '[]' none; do
  if [ "$runs" = none ]; then ci_state .; else ci_state "runs($runs)"; fi
  start=$SECONDS
  ci_wait FACTORY_CI_POLL=30
  expect_exit 0 "with the runs $runs"
  [ $((SECONDS - start)) -lt 15 ] || fail "with the runs $runs, ci-wait.sh waited $((SECONDS - start)) seconds"
  [ ! -s "$CI/sleeps" ] || fail "with the runs $runs, ci-wait.sh called sleep: $(sleeps)"
done

for c in failure cancelled timed_out action_required; do
  ci_state --arg c "$c" 'runs([{name: "check", status: "completed", conclusion: "success"},
    {name: "check macos", status: "completed", conclusion: $c}])'
  ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5
  expect_exit 1 "with the conclusion $c"
  grep -F "check macos" "$OUT" | grep -qF "$c" || fail "no line names the run 'check macos' and $c"
done
ci_state 'runs([{name: "lint", status: "completed", conclusion: "failure"},
  {name: "unit", status: "completed", conclusion: "cancelled"},
  {name: "docs", status: "completed", conclusion: "success"}])'
ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5
expect_exit 1 "with lint failed and unit cancelled"
grep -w "lint" "$OUT" | grep -qF failure || fail "no line names the run 'lint' and failure"
grep -w "unit" "$OUT" | grep -qF cancelled || fail "no line names the run 'unit' and cancelled"

ci_state 'runs([range(150) | {name: "run \(. + 1)", status: "completed",
  conclusion: (if . == 120 then "failure" else "success" end)}])'
ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5
expect_exit 1 "with 150 runs"
grep -qw "run 121" "$OUT" || fail "no line names run 121"

ci_state --arg e "$EARLIER_SHA" --arg b "$BASE_SHA" '
  runs_on($e; [{name: "check", status: "completed", conclusion: "failure"}])
  | runs_on($b; [{name: "check", status: "completed", conclusion: "failure"}])
  | runs([{name: "check", status: "completed", conclusion: "success"}])'
ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5
expect_exit 0 "with failed runs on other commits"

U=https://github.com/o/r/actions/runs/123/job/456
for c in failure cancelled timed_out action_required stale startup_failure; do
  ci_state --arg c "$c" --arg u "$U" 'runs([{name: "check", status: "completed", conclusion: "success",
      details_url: "https://github.com/o/r/actions/runs/1/job/1"},
    {name: "check macos", status: "completed", conclusion: $c, details_url: $u}])'
  ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5
  expect_exit 1 "with the conclusion $c and a details_url"
  grep -F "check macos" "$OUT" | grep -qF "$U" || fail "the line for 'check macos' ($c) doesn't contain $U"
done
ci_state 'runs([{name: "lint", status: "completed", conclusion: "failure",
    details_url: "https://github.com/o/r/actions/runs/11/job/21"},
  {name: "unit", status: "completed", conclusion: "cancelled",
    details_url: "https://github.com/o/r/actions/runs/12/job/22"}])'
ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5
expect_exit 1 "with lint and unit failed, each with a details_url"
grep -w lint "$OUT" | grep -qF "runs/11/job/21" || fail "the line for 'lint' doesn't contain its URL"
grep -w unit "$OUT" | grep -qF "runs/12/job/22" || fail "the line for 'unit' doesn't contain its URL"

for u in missing null '""'; do
  if [ "$u" = missing ]; then extra=""; else extra=", \"details_url\": $u"; fi
  ci_state "runs([{\"name\": \"check macos\", \"status\": \"completed\", \"conclusion\": \"cancelled\"$extra}])"
  ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5
  expect_exit 1 "with details_url $u"
  line="$(grep -F "check macos" "$OUT")" || fail "with details_url $u, no line names 'check macos'"
  grep -qF cancelled <<<"$line" || fail "the line for 'check macos' doesn't name its conclusion: $line"
  ! grep -qF null <<<"$line" || fail "the line for 'check macos' says null: $line"
done

for wf in '[]' '["disabled_manually"]' '["disabled_inactivity", "disabled_fork"]'; do
  ci_state "workflows($wf)"
  start=$SECONDS
  ci_wait FACTORY_CI_POLL=30 FACTORY_CI_WAIT=120
  expect_exit 0 "with the workflows $wf"
  [ $((SECONDS - start)) -lt 15 ] || fail "with the workflows $wf, ci-wait.sh waited $((SECONDS - start)) seconds"
  [ "$(polls)" = 1 ] || fail "with the workflows $wf, ci-wait.sh polled $(polls) times"
done
exit 0
