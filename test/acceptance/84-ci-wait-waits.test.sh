#!/usr/bin/env bash
# #84, #116, #158: Given runs on the PR's head that go on, or that start late, when ci-wait.sh runs, then it waits
# as its settings say:
# - #84: a run that hasn't finished, and that ends success while the script waits: it exits 0 after the run ends.
#   The run is queued at poll 1, in progress at poll 2, and ends success at poll 3. FACTORY_CI_POLL is 1. "After the
#   run ends": it was still running at each change, so it made at least 3 polls.
# - #84: a run still queued or in progress after FACTORY_CI_WAIT seconds: it exits 2 and prints a line that names
#   each run still going. One run queued and one in progress, with a passing run beside them. FACTORY_CI_WAIT is 3
#   and FACTORY_CI_POLL is 1. The passing run isn't named as still going.
# - #116: a repo with CI and a head that gets no runs within FACTORY_CI_START seconds: it exits 0, and its output
#   says that no CI ran. The repo has one active workflow beside disabled ones, and the head never gets a run.
#   FACTORY_CI_START is 4, FACTORY_CI_POLL is 1 and FACTORY_CI_WAIT is 120. It waits the 4 seconds first: it ends
#   no sooner than 3 seconds after it starts, having polled more than once. "Says that no CI ran": a line of its
#   output contains "no CI ran", in any case.
# - #116: a repo with CI and a head with no runs, when runs appear after 3 polls and one fails: it exits 1. The repo
#   has one active workflow. Polls 1 to 3 see no runs. From poll 4 two runs are in progress, and from poll 5 one has
#   ended success and the other failure. FACTORY_CI_POLL is 1. It exits 1 once it has seen the failure, and names
#   the run that failed.
# - #116: the same, when the runs succeed: it exits 0 only after they complete. The repo has one active workflow
#   beside a disabled one. From poll 4 the runs are queued and in progress, and from poll 6 they have all completed:
#   success, neutral and skipped. "Only after they complete": it made at least 6 polls.
# - #116: FACTORY_CI_START that isn't a whole number of seconds: it exits 3, as for its other settings. "Isn't a
#   whole number": letters, a decimal, a sign, white space around a number, hex, an exponent, a unit, a digit that
#   isn't ASCII, a byte that isn't valid UTF-8, and a control character or a newline after a number. The repo has
#   CI, and the head's one run has ended success, so a script that ignored FACTORY_CI_START would exit 0. A leading
#   zero is still a whole number: with it, the script exits 0.
# - #158: a value of 9 digits or fewer, with or without leading zeros: ci-wait.sh uses it as before.
#   FACTORY_CI_WAIT: with a run that never finishes and FACTORY_CI_POLL=1, 2 and 000000002 give up with exit 2
#   after about 2 seconds. 999999999 waits through 3 polls for runs that then succeed, and exits 0.
#   FACTORY_CI_POLL: sleep is asked for that many seconds: 7 and 000000007 ask for 7, 999999999 for 999999999, and
#   0 and 000000000 for 1, as before. A leading zero isn't octal.
# The cases that count polls use the fake sleep, so they don't wait. The cases of FACTORY_CI_WAIT and
# FACTORY_CI_START wait for real, since ci-wait.sh counts those in seconds: they run at the same time, in the
# background, beside the other cases.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/84-lib.sh"
ci_fixture

QUEUED='[{"name": "check", "status": "queued", "conclusion": null}]'
ci_wait_bg wait-2 "workflows([\"active\"]) | runs($QUEUED)" FACTORY_CI_POLL=1 FACTORY_CI_WAIT=2
ci_wait_bg wait-000000002 "workflows([\"active\"]) | runs($QUEUED)" FACTORY_CI_POLL=1 FACTORY_CI_WAIT=000000002
ci_wait_bg timeout 'runs([{name: "done run", status: "completed", conclusion: "success"},
  {name: "slow one", status: "queued", conclusion: null},
  {name: "slow two", status: "in_progress", conclusion: null}])' FACTORY_CI_POLL=1 FACTORY_CI_WAIT=3
ci_wait_bg no-start 'workflows(["disabled_inactivity", "active", "disabled_fork"])' \
  FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120 FACTORY_CI_START=4

ci_state 'runs([{name: "check", status: "completed", conclusion: "success"},
  {name: "check macos", status: "queued", conclusion: null}])'
runs_at 2 '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "in_progress", "conclusion": null}]'
runs_at 3 '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "completed", "conclusion": "success"}]'
ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120
expect_exit 0 "with a run that finishes"
[ "$(polls)" -ge 3 ] || fail "ci-wait.sh ended after $(polls) polls, while the run was queued or in progress"

ci_state 'workflows(["active"])'
runs_at 4 '[{"name": "check", "status": "in_progress", "conclusion": null},
  {"name": "check macos", "status": "in_progress", "conclusion": null}]'
runs_at 5 '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "completed", "conclusion": "failure"}]'
ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120 FACTORY_CI_START=60
expect_exit 1 "with runs that start late and fail"
[ "$(polls)" -ge 5 ] || fail "ci-wait.sh exited after $(polls) polls, before the run failed"
expect_output "check macos"

ci_state 'workflows(["disabled_manually", "active"])'
runs_at 4 '[{"name": "check", "status": "queued", "conclusion": null},
  {"name": "check macos", "status": "in_progress", "conclusion": null},
  {"name": "lint", "status": "queued", "conclusion": null}]'
runs_at 6 '[{"name": "check", "status": "completed", "conclusion": "success"},
  {"name": "check macos", "status": "completed", "conclusion": "neutral"},
  {"name": "lint", "status": "completed", "conclusion": "skipped"}]'
ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=120 FACTORY_CI_START=60
expect_exit 0 "with runs that start late and pass"
[ "$(polls)" -ge 6 ] || fail "ci-wait.sh exited 0 after $(polls) polls, before the runs completed"

ci_state 'workflows(["active"]) | runs([{name: "check", status: "completed", conclusion: "success"}])'
for v in abc 2.5 -3 +3 " 3" "3 " 0x10 1e3 3s "٣" $'\xff' $'3\t' $'3\x01' $'3\n'; do
  ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 FACTORY_CI_START="$v"
  [ "$STATUS" = 3 ] || fail "with FACTORY_CI_START='$v', expected exit status 3, got $STATUS"
done
ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=5 FACTORY_CI_START=08
expect_exit 0 "with FACTORY_CI_START=08"

# poll3: a run that is queued at polls 1 and 2, and ends success at poll 3.
poll3() {
  ci_state "workflows([\"active\"]) | runs($QUEUED)"
  runs_at 3 '[{"name": "check", "status": "completed", "conclusion": "success"}]'
}
poll3
ci_wait FACTORY_CI_POLL=1 FACTORY_CI_WAIT=999999999
[ "$STATUS" = 0 ] || fail "with FACTORY_CI_WAIT=999999999, expected exit status 0, got $STATUS"
[ "$(polls)" = 3 ] || fail "with FACTORY_CI_WAIT=999999999, expected 3 polls, got $(polls)"
for pair in 7:7 000000007:7 999999999:999999999 0:1 000000000:1 010:10; do
  v="${pair%%:*}"; want="${pair#*:}"
  poll3
  ci_wait FACTORY_CI_POLL="$v" FACTORY_CI_WAIT=120
  [ "$STATUS" = 0 ] || fail "with FACTORY_CI_POLL=$v, expected exit status 0, got $STATUS"
  [ "$(sleeps | sort -u)" = "$want" ] \
    || fail "with FACTORY_CI_POLL=$v, expected ci-wait.sh to ask sleep for $want seconds, got: $(sleeps)"
done

wait
for v in 2 000000002; do
  ci_bg_result "wait-$v"
  [ "$STATUS" = 2 ] || fail "with FACTORY_CI_WAIT=$v, expected exit status 2, got $STATUS"
  [ "$TOOK" -ge 1 ] && [ "$TOOK" -le 15 ] || fail "with FACTORY_CI_WAIT=$v, ci-wait.sh waited ${TOOK}s, not 2"
done
ci_bg_result timeout
expect_exit 2 "with runs still going after FACTORY_CI_WAIT"
expect_output "slow one"
expect_output "slow two"
! grep -qF "done run" "$OUT" || fail "the output names the run that passed"
ci_bg_result no-start
expect_exit 0 "with no run within FACTORY_CI_START"
[ "$TOOK" -ge 3 ] || fail "ci-wait.sh ended after $TOOK seconds, before FACTORY_CI_START"
[ "$(polls "$FX/bg-no-start/log")" -gt 1 ] || fail "ci-wait.sh polled only $(polls "$FX/bg-no-start/log") times"
[ "$TOOK" -lt 60 ] || fail "ci-wait.sh waited $TOOK seconds, well past FACTORY_CI_START"
grep -qi "no CI ran" "$OUT" || fail "the output doesn't say that no CI ran"
exit 0
