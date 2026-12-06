#!/usr/bin/env bash
# #182: Given a PR comment that holds factory-cause: lines before its verdict line, when the gate runs, then it
# reads that comment's verdict.
# The comment, as verify-pr writes it: findings, then one factory-cause: line for each finding, then the verdict
# line for the head, naming the newest lock, then a footer. The cases: one cause line or five, every line ending
# in LF or in CRLF. A fail verdict gives the one reason "- verifier said: fail", even when an older comment held a
# pass for the same head, and the PR doesn't merge. The same comment with a pass verdict lets the gate merge
# (--dry-run).
source "$(dirname "$0")/../lib/factory.sh"
for eol in lf crlf; do
  for causes in "code" "criterion test check code tooling"; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      source "$(dirname "$0")/122-lib.sh"
      locked_pr 1
      # comment <verdict>: print the comment's body.
      comment() {
        local c body
        body=$'## Findings\n\n- app.py:3 is wrong.\n\n'
        for c in $causes; do body+="factory-cause: $c"$'\n'; done
        body+=$'\n'"factory-verdict: $1 $HEAD_SHA acceptance/5.1"$'\n\n---\n_A footer_\n'
        [ "$eol" = lf ] || body="${body//$'\n'/$'\r\n'}"
        printf '%s' "$body"
      }
      fx_verdicts 9 "factory-verdict: pass $HEAD_SHA acceptance/5.1" "$(comment fail)"
      fx_gate 9 --dry-run
      expect_one_refusal "- verifier said: fail"
      fx_gate 9
      expect_one_refusal "- verifier said: fail"
      state_is '.pulls["9"].merged == false'
      fx_verdicts 9 "$(comment pass)"
      would_merge
    ) || { echo "case: causes '$causes', $eol" >&2; exit 1; }
  done
done
exit 0
