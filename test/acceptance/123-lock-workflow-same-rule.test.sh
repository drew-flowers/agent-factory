#!/usr/bin/env bash
# #123: Given the workflow file in `.github/workflows` and its template in `skills/shape/templates`, then both hold
# the same rule.
# The script of each file refuses a first lock that comes after a code commit, refuses one whose commit also
# changes a code file, and makes the tag for one that is on the base.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
for wf in "$LOCK_WORKFLOW" "$ROOT/.github/workflows/factory-lock.yml"; do
  for c in after-code other-file on-base; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      fx_repo main on
      fx_issue_branch 5
      case "$c" in
        after-code) code_commit a ;;
        other-file) echo code > "$WORK/code.txt" ;;
      esac
      tests_commit
      ask_lock "$wf"
      if [ "$c" = on-base ]; then expect_locked acceptance/5; else expect_refused; fi
    ) || { echo "case: $c, with $wf" >&2; exit 1; }
  done
done
exit 0
