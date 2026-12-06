#!/usr/bin/env bash
# #181: The lock workflow never moves a tag. When another lock takes the tag after the workflow has read origin's
# tags, the workflow leaves that tag where it is, and replies `factory-lock refused:`.
# "Another lock takes the tag": a git on PATH that, right after it lists origin's tags, creates acceptance/5 on
# origin at another commit, so the workflow chose acceptance/5 as free. Each copy.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/123-lib.sh"
source "$(dirname "$0")/181-lib.sh"
run_case() { # <workflow>
  ( source "$(dirname "$0")/../lib/factory.sh"
    fx_repo main on
    other="$(git -C "$ORIGIN" rev-parse main)"
    mkdir -p "$FX/race-bin"
    printf '%s\n' "#!$(command -v bash)" "real=$(printf '%q' "$(command -v git)")" \
      '"$real" "$@"; s=$?' \
      'if [ "${1:-}" = ls-remote ] && [ "${2:-}" = --tags ] && [ ! -e "$FX_RACE_DONE" ]; then' \
      '  : > "$FX_RACE_DONE"; "$real" -C "$FX_RACE_ORIGIN" tag acceptance/5 "$FX_RACE_AT" || exit 99' \
      'fi' 'exit "$s"' > "$FX/race-bin/git"
    chmod +x "$FX/race-bin/git"
    fx_issue_branch 5
    tests_commit
    export FX_RACE_DONE="$FX/race-done" FX_RACE_ORIGIN="$ORIGIN" FX_RACE_AT="$other"
    PATH="$FX/race-bin:$PATH" ask_lock "$1"
    [ -e "$FX_RACE_DONE" ] || fail "setup: the workflow didn't list origin's tags with git ls-remote --tags"
    [ "$(fx_tag acceptance/5)" = "$other" ] || fail "acceptance/5 moved from $other to $(fx_tag acceptance/5)"
    [ "$(git -C "$ORIGIN" tag -l 'acceptance/*')" = acceptance/5 ] \
      || fail "expected only acceptance/5 on origin, got: $(git -C "$ORIGIN" tag -l 'acceptance/*')"
    [ "$(fx_comments 5 | wc -l)" -eq $((BEFORE + 1)) ] || fail "expected one reply on issue 5, got: $(fx_comments 5)"
    case "$(fx_comments 5 | tail -n 1 | jq -r .)" in
      "factory-lock refused:"*) ;;
      *) fail "the reply doesn't start with 'factory-lock refused:': $(fx_comments 5 | tail -n 1)" ;;
    esac
  ) || { echo "workflow: $1" >&2; exit 1; }
}
for wf in "${LOCK_COPIES[@]}"; do run_case "$wf"; done
exit 0
