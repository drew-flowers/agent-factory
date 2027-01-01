# shellcheck shell=bash
# The gate's calls after the merge. merge-gate.sh sources it. Runs on macOS's bash 3.2.
# Its first command names the variables that it shares with merge-gate.sh, which shellcheck can't follow.

: "${base-}" "${default-}" "${flags-}" "${labels-}" "${n-}"

# finish: the calls after the merge: remove factory:review from the issue, add factory:flagged and post the
# factory-flags: comment when there are flags, and close the issue when the base isn't the default branch. Each
# call that is already done is skipped, so a second run posts no second comment.
# Returns 1, naming each call that failed and the next step, if any failed. Reads $labels and $flags.
finish() {
  local failed=() posted
  if grep -qx 'factory:review' <<<"$labels"; then
    gh api -X DELETE "$R/issues/$n/labels/factory:review" >/dev/null || failed+=("remove factory:review from issue #$n")
  fi
  if [ ${#flags[@]} -gt 0 ]; then
    if ! grep -qx 'factory:flagged' <<<"$labels"; then
      gh api -X POST "$R/issues/$n/labels" -f 'labels[]=factory:flagged' >/dev/null \
        || failed+=("add factory:flagged to issue #$n")
    fi
    if ! posted="$(list "$R/issues/$PR/comments" '.[].body')"; then
      failed+=("read the comments of PR $PR, to post the factory-flags: comment")
    elif ! grep -q '^factory-flags:' <<<"$posted"; then
      gh api -X POST "$R/issues/$PR/comments" -f body="factory-flags: $(printf '%s; ' "${flags[@]}")" >/dev/null \
        || failed+=("post the factory-flags: comment on PR $PR")
    fi
  fi
  if [ "$base" != "$default" ]; then
    gh api -X PATCH "$R/issues/$n" -f state=closed -f state_reason=completed >/dev/null || failed+=("close issue #$n")
  fi
  [ ${#failed[@]} -gt 0 ] || return 0
  echo "GATE: MERGE NOT FINISHED"
  echo "PR $PR is merged into $base, but these calls after the merge failed:"
  printf -- '- %s\n' "${failed[@]}"
  echo "Run the gate on PR $PR again: it makes the calls that are left."
  return 1
}
