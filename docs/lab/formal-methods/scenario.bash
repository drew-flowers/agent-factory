#!/usr/bin/env bash
# scenario.bash "<verdict> <base> <auto> <risk> <prot> <ci> <lock> <check>"
# Build that state on a throwaway repo and a fake GitHub, run the real merge-gate.sh with --dry-run, and print
# "<scenario>\t<outcome> <names>" in the Lean model's words. Run from the product checkout's root.
key="$1"; read -r v base auto risk prot ci lock check <<<"$key"
source "$PWD/test/lib/factory.sh"
T=test/acceptance/5.test.sh
fx_repo main "$auto"
case "$check" in
  fail) fx_check main fail ;;
  noresults) fx_check_script main 'exit 0' ;;
  testfail) fx_check_script main "printf 'pass $T\nfail $T\n' > \"\$FACTORY_RESULTS\"" ;;
  testmissing) fx_check_script main "printf 'pass other\n' > \"\$FACTORY_RESULTS\"" ;;
esac
b=main; [ "$base" = milestone ] && { fx_branch milestone-1; b=milestone-1; }
fx_issue_branch 5 "$b"; fx_write_test 5 'exit 0'; fx_commit_here "Add acceptance tests for #5"
[ "$lock" = ok ] && { g tag acceptance/5; g push -q origin refs/tags/acceptance/5; }
echo change > "$WORK/change.txt"; [ "$prot" = 1 ] && echo note >> "$WORK/CLAUDE.md"
fx_commit_here "Implement #5"; fx_pr_open 5 9 "$b"
labels='[{"name": "factory:review"}]'
[ "$risk" = none ] || labels="[{\"name\": \"factory:review\"}, {\"name\": \"risk:$risk\"}]"
fx_state --argjson l "$labels" '.issues["5"].labels = $l'
[ "$base" = milestone ] && fx_state '.issues["5"].milestone = {number: 1}'
if [ "$v" = none ]; then fx_verdicts 9; else fx_verdicts 9 "factory-verdict: $v $HEAD_SHA"; fi
case "$ci" in
  ok) fx_check_runs "$HEAD_SHA" '[{"status": "completed", "conclusion": "success", "name": "t"}]' ;;
  failed) fx_check_runs "$HEAD_SHA" '[{"status": "completed", "conclusion": "failure", "name": "t"}]' ;;
  going) fx_check_runs "$HEAD_SHA" '[{"status": "in_progress", "conclusion": null, "name": "t"}]' ;;
esac
fx_gate 9 --dry-run
case "$(grep -m1 '^GATE: ' "$OUT")" in
  "GATE: NOT READY") o=notReady ;; "GATE: NEEDS OWNER") o=needsOwner ;; "GATE: WOULD MERGE"*) o=merged ;; *) o="unknown($STATUS)" ;;
esac
names="$(grep '^- ' "$OUT" | sed -E "
  s/^- PR isn't open.*/notOpen/; s/^- PR is a draft.*/draft/; s/^- branch is behind.*/behind/
  s/^- PR body doesn't close.*/bodyDoesntClose/; s/^- PR targets.*/wrongBase/
  s/^- no acceptance tests locked.*/noLock/; s/^- acceptance tests amended more.*/tooManyAmendments/
  s/^- acceptance.* adds no acceptance tests/lockAddsNoTests/; s/^- locked test changed.*/lockedChanged/
  s/^- changes an acceptance test it doesn't own.*/foreignTest/
  s/^- no verdict for.*/noVerdict/; s/^- verifier said.*/verdictFail/
  s/^- can't read the CI runs.*/ciUnreadable/; s/^- CI still running.*/ciRunning/; s/^- CI failed.*/ciFailed/
  s/^- check failed on a clean checkout.*/checkFailed/; s/^- the check reported no test results.*/noResults/
  s/^- locked test didn't pass.*/lockedNotPassed/; s/^- locked test didn't run.*/lockedNotRun/
  s/^- verifier says this needs a person.*/humanVerdict/; s/^- AUTO_MERGE is off.*/autoMergeOff/
  s/^- issue #5 isn't risk:low.*/notRiskLow/; s/^- issue #5 is risk:high.*/riskHigh/
  s/^- touches protected paths.*/protectedPaths/; s/^- .* changed lines is over.*/overSize/" | paste -sd, -)"
printf '%s\t%s %s\n' "$key" "$o" "$names"
